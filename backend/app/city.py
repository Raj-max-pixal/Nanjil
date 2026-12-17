"""People of Kumari: opt-in pins on the 3D district map.

Privacy by design: a person chooses a *town*, never an address. The pin is
placed deterministically a few hundred metres from that town's centre, so the
map never reveals where anyone lives or works.
"""

import hashlib
import math
from datetime import datetime
from uuid import uuid4

from pydantic import BaseModel, Field, field_validator
from sqlalchemy import select
from sqlalchemy.orm import Session

from .models import CityPersonRecord
from .places_catalog import TOWNS
from .trust import add_audit


class CityPersonSubmit(BaseModel):
    headline: str = Field(min_length=3, max_length=80)
    building: str = Field(min_length=3, max_length=240)
    town: str
    link: str | None = Field(default=None, max_length=300)

    @field_validator("link")
    @classmethod
    def _https_only(cls, value: str | None) -> str | None:
        if value is None or value == "":
            return None
        if not value.startswith("https://") or " " in value:
            raise ValueError("Links must start with https://")
        return value


class CityPerson(BaseModel):
    id: str
    name: str
    headline: str
    building: str
    town: str
    latitude: float
    longitude: float
    link: str | None = None
    status: str
    review_note: str | None = None
    created_at: datetime


def pin_position(user_id: str, town: str) -> tuple[float, float]:
    """Stable position 150-700 m from the town centre. Never an exact location."""
    lat, lon = TOWNS[town]
    digest = hashlib.sha256(user_id.encode()).digest()
    angle = int.from_bytes(digest[:4], "big") / 2**32 * 2 * math.pi
    metres = 150 + int.from_bytes(digest[4:8], "big") / 2**32 * 550
    dlat = metres * math.cos(angle) / 111_320
    dlon = metres * math.sin(angle) / (111_320 * math.cos(math.radians(lat)))
    return round(lat + dlat, 6), round(lon + dlon, 6)


def schema(record: CityPersonRecord) -> CityPerson:
    return CityPerson(
        id=record.id, name=record.name, headline=record.headline,
        building=record.building, town=record.town, latitude=record.latitude,
        longitude=record.longitude, link=record.link, status=record.status,
        review_note=record.review_note, created_at=record.created_at,
    )


class CityRepository:
    def __init__(self, session: Session):
        self.session = session

    def approved(self, limit: int = 500) -> list[CityPerson]:
        rows = self.session.scalars(
            select(CityPersonRecord)
            .where(CityPersonRecord.status == "approved")
            .order_by(CityPersonRecord.created_at)
            .limit(limit)
        )
        return [schema(row) for row in rows]

    def mine(self, user_id: str) -> CityPerson | None:
        record = self.session.scalar(select(CityPersonRecord).where(CityPersonRecord.user_id == user_id))
        return schema(record) if record else None

    def upsert(self, user: dict, payload: CityPersonSubmit) -> CityPerson:
        if payload.town not in TOWNS:
            raise ValueError("invalid_town")
        lat, lon = pin_position(user["id"], payload.town)
        record = self.session.scalar(select(CityPersonRecord).where(CityPersonRecord.user_id == user["id"]))
        if record is None:
            record = CityPersonRecord(id=str(uuid4()), user_id=user["id"])
            self.session.add(record)
        record.name = user["full_name"]
        record.headline = payload.headline.strip()
        record.building = payload.building.strip()
        record.town = payload.town
        record.latitude, record.longitude = lat, lon
        record.link = payload.link
        # Any edit goes back through review so approved text cannot be swapped silently.
        record.status = "pending"
        record.review_note = None
        self.session.commit()
        return schema(record)

    def delete(self, user_id: str) -> bool:
        record = self.session.scalar(select(CityPersonRecord).where(CityPersonRecord.user_id == user_id))
        if record is None:
            return False
        self.session.delete(record)
        self.session.commit()
        return True

    def pending(self, limit: int = 100) -> list[CityPerson]:
        rows = self.session.scalars(
            select(CityPersonRecord)
            .where(CityPersonRecord.status == "pending")
            .order_by(CityPersonRecord.created_at)
            .limit(limit)
        )
        return [schema(row) for row in rows]

    def decide(self, person_id: str, reviewer_id: str, approve: bool, note: str | None) -> CityPerson:
        record = self.session.get(CityPersonRecord, person_id)
        if record is None:
            raise KeyError("person_not_found")
        if record.status != "pending":
            raise ValueError("already_decided")
        if not approve and not (note and note.strip()):
            raise ValueError("reason_required")
        record.status = "approved" if approve else "rejected"
        record.review_note = note
        add_audit(
            self.session, reviewer_id,
            "city_person.approved" if approve else "city_person.rejected",
            "city_person", record.id, {"town": record.town},
        )
        self.session.commit()
        return schema(record)
