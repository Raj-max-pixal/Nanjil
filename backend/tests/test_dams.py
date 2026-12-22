import io
from datetime import date, timedelta

import pytest

from app import dams
from tests.test_city_people import client  # noqa: F401

DAY = date(2026, 12, 22)
# Text as it comes out of the real report, with names broken across lines.
REPORT = """BASIN WISE SURFACE WATER STORAGE POSITION OF TAMILNADU (as on
22-12-2026)
Total 204.01 22.27 10.92 %
84 Kodaiyar Kanniyaku

mari
Pechipparai 48.00 4350.00 29.9 2029 46.6437

85 Kodaiyar Kanniyaku
mari

Perunchani 77.00 2890.00 44.02 638 22.0761
86 Kodaiyar Kanniyaku
mari

Chittar I 18.00 393.00 8.86 154.45 39.3003
87 Kodaiyar Kanniyaku Chittar II 18.00 600.00 8.95 250.21 41.7017
mari
88 Kodaiyar Kanniyaku

mari
Mabazhath
uraiyar
54.12 44.54 46.92 35.83 80.4445
89 Kodaiyar Poigaiyar 42.65 104.85 15.1 24.02 22.9089
"""
# Rows are never closed on the real page.
FLOWS = """<table><thead><tr class="danger"><th>Reservoirs</th></tr></thead>
<tr class="bg-info" >
           <td>Pechiparai</td>\r
           <td>48</td><td>4350</td><td>29.9</td><td>2029</td><td>388</td><td>1,519</td><td>41.68</td><td>3432</td>
           <tr>

<tr class="bg-info" >
           <td>Perunchani</td>
           <td>77</td><td>2890</td><td>70.5</td><td>638</td><td>43</td><td>200</td><td>65.04</td><td>1823</td>
           <tr>
</table>"""


@pytest.fixture(autouse=True)
def fresh(monkeypatch):
    monkeypatch.setattr(dams, "_last_try", 0.0)
    monkeypatch.setattr(dams, "_absent", set())
    monkeypatch.setattr(dams, "today_ist", lambda: DAY)


def test_reads_every_dam_from_the_report():
    rows = dams.parse_report(REPORT, DAY)
    assert set(rows) == set(dams.DAMS)
    assert rows["pechiparai"] == (29.9, 2029)
    assert rows["chittar-1"] == (8.86, 154.45)
    assert rows["chittar-2"] == (8.95, 250.21)
    assert rows["mambazhathuraiyaru"] == (46.92, 35.83)


def test_a_report_for_another_day_is_ignored():
    assert dams.parse_report(REPORT, DAY - timedelta(days=1)) == {}


def test_values_in_the_wrong_rows_are_rejected():
    # As published for 6 March 2025.
    text = """as on 06-03-2025 Pechipparai 48.00 4350.00 60.53 3705 85.2 Perunchani 77.00 2890.00 72.32 32 1.1
    Chittar I 18.00 393.00 22.5 1261 320.9 Chittar II 18.00 600.00 31.16 232.3 38.7"""
    assert dams.parse_report(text, date(2025, 3, 6)) == {}


def test_reads_a_real_pdf_file():
    canvas = pytest.importorskip("reportlab.pdfgen.canvas")
    out = io.BytesIO()
    page = canvas.Canvas(out)
    for i, line in enumerate(REPORT.splitlines()):
        page.drawString(40, 800 - 15 * i, line)
    page.save()

    class Client:
        def get(self, url):
            assert url.endswith("reservoir_22-12-2026.pdf")
            return dams.httpx.Response(200, content=out.getvalue(), request=dams.httpx.Request("GET", url))

    assert len(dams.fetch_report(Client(), DAY)) == 6


def test_flows_are_read_by_name():
    flows = dams.parse_flows(FLOWS)
    assert flows["pechiparai"] == (29.9, 388, 1519)
    assert flows["perunchani"] == (70.5, 43, 200)


def test_levels_history_and_flows(client, monkeypatch):  # noqa: F811
    asked = []

    def fetch(_, day):
        asked.append(day)
        if day == DAY - timedelta(days=5):
            return None
        shift = (DAY - day).days if day.year == 2026 and DAY - day < timedelta(days=40) else -10
        return {"pechiparai": (29.9 + shift, 2029), "perunchani": (44.02, 638)}

    monkeypatch.setattr(dams, "fetch_report", fetch)
    monkeypatch.setattr(dams, "fetch_flows", lambda _: dams.parse_flows(FLOWS))

    first = client.get("/api/v1/dams").json()
    assert first["updating"] is True
    assert first["dams"][0]["latest"]["level_ft"] == 29.9
    assert len(asked) == 31  # the first look, then the rest, each day once

    second = client.get("/api/v1/dams").json()
    assert second["updating"] is False
    big, other = second["dams"][:2]
    assert big["previous"] == {"date": "2026-12-21", "level_ft": 30.9, "storage_mcft": 2029, "percent": 46.6}
    assert big["last_year"]["date"] == "2025-12-22"
    assert (big["inflow_cusecs"], big["outflow_cusecs"], big["flow_date"]) == (388, 1519, "2026-12-22")
    assert len(big["history"]) == 29
    # This row's level matches no recent day, so its flow has no known date.
    assert other["inflow_cusecs"] is None
    assert second["dams"][5]["latest"] is None
    assert len(asked) == 31


def test_source_down_is_not_an_error(client, monkeypatch):  # noqa: F811
    def down(*_):
        raise dams.httpx.ConnectError("down")

    monkeypatch.setattr(dams, "fetch_report", down)
    monkeypatch.setattr(dams, "fetch_flows", down)
    r = client.get("/api/v1/dams")
    assert r.status_code == 200
    assert all(d["latest"] is None for d in r.json()["dams"])
