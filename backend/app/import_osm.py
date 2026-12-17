"""Import real Kanyakumari places from OpenStreetMap (Overpass JSON).

    # 1. On a machine with internet access, download the data:
    python -m app.import_osm --fetch overpass.json
    # 2. Import it into the database that DATABASE_URL points to:
    python -m app.import_osm --file overpass.json

Only facts present in OpenStreetMap are stored. Ratings, review counts, prices
and images are never invented: imported places start with no rating. Re-running
is safe; places are matched by their OSM id, and only places that came from this
importer (source="osm") are ever updated.

Data (c) OpenStreetMap contributors, ODbL. Keep the attribution visible in the app.
"""

import argparse
import json
import sys
import urllib.parse
import urllib.request
from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from .models import PlaceRecord
from .places_catalog import CATEGORIES, DISTRICT_BBOX, classify_osm, nearest_town

OVERPASS_URL = "https://overpass-api.de/api/interpreter"
_S, _W, _N, _E = DISTRICT_BBOX
_BOX = f"({_S},{_W},{_N},{_E})"
OVERPASS_QUERY = f"""[out:json][timeout:180];
(
  nwr["amenity"~"^(school|kindergarten|college|university|hospital|clinic|bank|restaurant|cafe|fast_food|place_of_worship|marketplace|bus_station|townhall|courthouse|police|post_office|fire_station|pharmacy)$"]["name"]{_BOX};
  nwr["office"="government"]["name"]{_BOX};
  nwr["shop"]["name"]{_BOX};
  nwr["tourism"~"^(hotel|guest_house|hostel|motel|resort|attraction|viewpoint|museum|gallery|zoo|theme_park)$"]["name"]{_BOX};
  nwr["natural"="beach"]["name"]{_BOX};
  nwr["waterway"="waterfall"]["name"]{_BOX};
  nwr["leisure"~"^(park|garden)$"]["name"]{_BOX};
  nwr["historic"~"^(monument|memorial|castle|fort|ruins)$"]["name"]{_BOX};
  nwr["railway"="station"]["name"]{_BOX};
);
out center tags;
"""

LABELS = {c: c.rstrip("s") if c.endswith("s") and c not in {"Places"} else c for c in CATEGORIES}


def fetch(path: str) -> None:
    request = urllib.request.Request(
        OVERPASS_URL,
        data=urllib.parse.urlencode({"data": OVERPASS_QUERY}).encode(),
        headers={"User-Agent": "NammaKumari-importer/1.0"},
    )
    with urllib.request.urlopen(request, timeout=240) as response:  # noqa: S310 - fixed https URL
        with open(path, "wb") as handle:
            handle.write(response.read())


def _clean(value: str | None, limit: int) -> str | None:
    value = (value or "").strip()
    return value[:limit] if value else None


def parse_elements(data: dict) -> tuple[list[dict], int]:
    """Return (places, skipped_count) from an Overpass JSON document."""
    places: list[dict] = []
    skipped = 0
    for element in data.get("elements", []):
        tags = element.get("tags") or {}
        name = _clean(tags.get("name:en") or tags.get("name"), 140)
        category = classify_osm(tags)
        point = element if "lat" in element else element.get("center") or {}
        lat, lon = point.get("lat"), point.get("lon")
        if not name or not category or lat is None or lon is None:
            skipped += 1
            continue
        if not (_S <= lat <= _N and _W <= lon <= _E):
            skipped += 1
            continue
        locality = (
            _clean(tags.get("addr:suburb") or tags.get("addr:city") or tags.get("addr:town") or tags.get("addr:village"), 100)
            or nearest_town(lat, lon)
        )
        address_parts = [tags.get("addr:housenumber"), tags.get("addr:street"), tags.get("addr:postcode")]
        website = _clean(tags.get("website") or tags.get("contact:website"), 300)
        places.append(
            {
                "osm_ref": f"{element['type'][0]}{element['id']}",
                "name": name,
                "category": category,
                "locality": locality,
                "summary": f"{LABELS[category]} in {locality}.",
                "latitude": float(lat),
                "longitude": float(lon),
                "address": _clean(", ".join(part for part in address_parts if part), 200),
                "phone": _clean(tags.get("phone") or tags.get("contact:phone"), 60),
                "website": website if website and website.startswith("https://") else None,
                "hours": _clean(tags.get("opening_hours"), 200),
            }
        )
    return places, skipped


def import_places(session: Session, data: dict) -> dict[str, int]:
    places, skipped = parse_elements(data)
    existing = {
        record.osm_ref: record
        for record in session.scalars(select(PlaceRecord).where(PlaceRecord.osm_ref.is_not(None)))
    }
    created = updated = 0
    for item in places:
        record = existing.get(item["osm_ref"])
        if record is None:
            session.add(PlaceRecord(id=f"osm-{uuid4().hex[:12]}", source="osm", status="approved", rating=0, review_count=0, **item))
            created += 1
        elif record.source == "osm":
            for key, value in item.items():
                if key != "summary" or record.summary.endswith("."):
                    setattr(record, key, value)
            updated += 1
    session.commit()
    return {"created": created, "updated": updated, "skipped": skipped}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--fetch", metavar="OUT.json", help="download Overpass data to a file")
    group.add_argument("--file", metavar="IN.json", help="import a downloaded Overpass file")
    args = parser.parse_args()
    if args.fetch:
        fetch(args.fetch)
        print(f"Saved {args.fetch}")
        return
    from .db import initialize_database, session_factory

    initialize_database()
    with open(args.file, encoding="utf-8") as handle:
        data = json.load(handle)
    with session_factory() as session:
        print(import_places(session, data))


if __name__ == "__main__":
    sys.exit(main())
