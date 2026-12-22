"""Water levels of the Kanyakumari dams, read from the state's daily reports.

TNSMART (Tamil Nadu State Disaster Management Authority) publishes one PDF a
day with the level and storage of each reservoir. The Agriculture department's
page adds inflow and outflow for the two largest. Readings are kept, so the app
can show changes and history. A report that fails the checks is skipped: the
archive does contain days with values in the wrong rows.
"""

import html
import io
import logging
import re
import threading
import time
from datetime import UTC, date, datetime, timedelta
from typing import Annotated

import httpx
from fastapi import APIRouter, BackgroundTasks, Depends
from pydantic import BaseModel
from pypdf import PdfReader
from sqlalchemy import select
from sqlalchemy.orm import Session, sessionmaker

from .db import get_session
from .models import DamLevelRecord

log = logging.getLogger("uvicorn.error")
router = APIRouter(prefix="/api/v1/dams")

REPORT = "https://beta-tnsmart.rimes.int/DATA/Rainfall/daily_reservoir/reservoir_{:%d-%m-%Y}.pdf"
FLOWS = "https://tnagriculture.in/ARS/home/reservoir"
IST = timedelta(hours=5, minutes=30)
HISTORY_DAYS = 30
RETRY_SECONDS = 20 * 60
MAX_REPORT_BYTES = 5 * 1024 * 1024

# id: (full depth in feet, full storage in million cubic feet). The pair is
# printed on the dam's row, so it finds the row however the name is wrapped.
DAMS = {
    "pechiparai": (48.0, 4350.0),
    "perunchani": (77.0, 2890.0),
    "chittar-1": (18.0, 393.0),
    "chittar-2": (18.0, 600.0),
    "mambazhathuraiyaru": (54.12, 44.54),
    "poigai": (42.65, 104.85),
}
FLOW_NAMES = {"pechiparai": "Pechiparai", "perunchani": "Perunchani"}

_lock = threading.Lock()
_last_try = 0.0
_absent: set[date] = set()


class Reading(BaseModel):
    date: date
    level_ft: float
    storage_mcft: float
    percent: float


class Dam(BaseModel):
    id: str
    full_ft: float
    capacity_mcft: float
    latest: Reading | None = None
    previous: Reading | None = None
    last_year: Reading | None = None
    inflow_cusecs: float | None = None
    outflow_cusecs: float | None = None
    flow_date: date | None = None
    history: list[Reading] = []


class DamReport(BaseModel):
    today: date
    updating: bool
    dams: list[Dam]


def today_ist() -> date:
    return (datetime.now(UTC) + IST).date()


def plausible(level: float, full: float, storage: float, capacity: float, percent: float) -> bool:
    share, depth = storage / capacity * 100, level / full * 100
    return (0 <= depth <= 105 and 0 <= share <= 105 and abs(share - percent) <= 2
            and share <= depth + 15 and depth - share <= 75)


def parse_report(text: str, day: date) -> dict[str, tuple[float, float]]:
    """Level and storage per dam, or nothing when the report is for another day."""
    flat = re.sub(r"\s+", " ", text)
    if not re.search(rf"as\s*on\s*({day:%d-%m-%Y}|{day:%Y-%m-%d})", flat):
        return {}
    found = {}
    number = r"(\d+(?:\.\d+)?)"
    for dam, (full, capacity) in DAMS.items():
        row = re.search(rf"(?<![\d.]){full:.2f} {capacity:.2f} {number} {number} {number}(?![\d.])", flat)
        if not row:
            continue
        level, storage, percent = map(float, row.groups())
        if plausible(level, full, storage, capacity, percent):
            found[dam] = (level, storage)
    return found


def parse_flows(page: str) -> dict[str, tuple[float, float, float]]:
    """Level, inflow and outflow from the Agriculture department's table."""
    found = {}
    # The page opens a new row instead of closing the last one.
    for row in re.split(r"<tr\b", page, flags=re.I):
        cells = [html.unescape(re.sub(r"<[^>]+>", "", c)).strip() for c in re.findall(r"<td\b[^>]*>(.*?)</td>", row, re.S | re.I)]
        for dam, name in FLOW_NAMES.items():
            if name not in cells:
                continue
            values = cells[cells.index(name) + 1:]
            try:
                full, _, level, _, inflow, outflow = (float(v.replace(",", "")) for v in values[:6])
            except ValueError:
                continue
            if full == DAMS[dam][0] and min(inflow, outflow) >= 0:
                found[dam] = (level, inflow, outflow)
    return found


def fetch_report(client: httpx.Client, day: date) -> dict[str, tuple[float, float]] | None:
    """None means that no report is published for the day."""
    response = client.get(REPORT.format(day))
    if response.status_code == 404 or (response.is_success and not response.content.startswith(b"%PDF")):
        return None
    response.raise_for_status()
    if len(response.content) > MAX_REPORT_BYTES:
        raise ValueError("report is too large")
    pages = PdfReader(io.BytesIO(response.content)).pages
    return parse_report("\n".join(page.extract_text() for page in pages[:20]), day)


def _year_before(day: date) -> date:
    return day.replace(year=day.year - 1, day=min(day.day, 28) if day.month == 2 else day.day)


def wanted_days(session: Session, today: date) -> list[date]:
    days = [today - timedelta(days=n) for n in range(HISTORY_DAYS)]
    days.insert(2, _year_before(today))
    known = set(session.scalars(select(DamLevelRecord.day).where(DamLevelRecord.day.in_(days)).distinct()))
    return [d for d in days if d not in known and d not in _absent]


def fetch_flows(client: httpx.Client) -> dict[str, tuple[float, float, float]]:
    return parse_flows(client.get(FLOWS).raise_for_status().text)


def _save_flows(session: Session, client: httpx.Client, today: date) -> None:
    for dam, (level, inflow, outflow) in fetch_flows(client).items():
        # That page can still show yesterday's row under today's date, so the
        # flow is stored on the day whose level it matches.
        rows = session.scalars(
            select(DamLevelRecord)
            .where(DamLevelRecord.dam == dam, DamLevelRecord.day >= today - timedelta(days=3))
            .order_by(DamLevelRecord.day.desc())
        ).all()
        match = next((r for r in rows if abs(r.level_ft - level) < 0.005), None)
        if match:
            match.inflow_cusecs, match.outflow_cusecs = inflow, outflow
    session.commit()


def refresh(factory: sessionmaker, limit: int | None = None) -> None:
    """Fetch the days that are missing, newest first. One run at a time."""
    global _last_try
    if not _lock.acquire(blocking=False):
        return
    try:
        today = today_ist()
        with factory() as session, httpx.Client(timeout=15, follow_redirects=True) as client:
            failures = 0
            for day in wanted_days(session, today)[:limit]:
                try:
                    rows = fetch_report(client, day)
                except Exception as error:
                    failures += 1
                    log.warning("Dam report %s failed: %s", day, type(error).__name__)
                    if failures == 3:
                        break
                    continue
                if not rows:
                    # Older days will not appear later; recent ones may.
                    if day < today - timedelta(days=2):
                        _absent.add(day)
                    continue
                for dam, (level, storage) in rows.items():
                    session.merge(DamLevelRecord(dam=dam, day=day, level_ft=level, storage_mcft=storage))
                session.commit()
            try:
                _save_flows(session, client, today)
            except Exception as error:
                session.rollback()
                log.warning("Dam flows failed: %s", type(error).__name__)
    finally:
        # A short first look must not hold back the full one.
        if limit is None:
            _last_try = time.monotonic()
        _lock.release()


def _reading(dam: str, record: DamLevelRecord) -> Reading:
    return Reading(date=record.day, level_ft=record.level_ft, storage_mcft=record.storage_mcft,
                   percent=round(record.storage_mcft / DAMS[dam][1] * 100, 1))


def build(session: Session, today: date) -> list[Dam]:
    start, year_ago = today - timedelta(days=HISTORY_DAYS), _year_before(today)
    records = session.scalars(
        select(DamLevelRecord)
        .where((DamLevelRecord.day >= start) | (DamLevelRecord.day == year_ago))
        .order_by(DamLevelRecord.day)
    ).all()
    dams = []
    for dam, (full, capacity) in DAMS.items():
        mine = [r for r in records if r.dam == dam]
        recent = [r for r in mine if r.day >= start]
        old = next((r for r in mine if r.day == year_ago), None)
        flow = next((r for r in reversed(recent) if r.inflow_cusecs is not None), None)
        dams.append(Dam(
            id=dam, full_ft=full, capacity_mcft=capacity,
            latest=_reading(dam, recent[-1]) if recent else None,
            previous=_reading(dam, recent[-2]) if len(recent) > 1 else None,
            last_year=_reading(dam, old) if old else None,
            inflow_cusecs=flow.inflow_cusecs if flow else None,
            outflow_cusecs=flow.outflow_cusecs if flow else None,
            flow_date=flow.day if flow else None,
            history=[_reading(dam, r) for r in recent]))
    return dams


@router.get("", response_model=DamReport)
def dam_levels(tasks: BackgroundTasks, session: Annotated[Session, Depends(get_session)]) -> DamReport:
    today = today_ist()
    factory = sessionmaker(session.get_bind(), expire_on_commit=False)
    due = not _last_try or time.monotonic() - _last_try > RETRY_SECONDS
    dams = build(session, today)
    if due and not any(d.latest for d in dams):
        session.rollback()  # do not hold a transaction while reading the reports
        refresh(factory, limit=2)
        session.expire_all()
        dams = build(session, today)
    if due:
        tasks.add_task(refresh, factory)
    return DamReport(today=today, updating=due or _lock.locked(), dams=dams)
