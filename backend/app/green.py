"""Green Kumari: trees people planted, and a promise to avoid throwaway plastic.

The public list shows only what was planted and where, never who planted it.
"""

from datetime import UTC, datetime
from typing import Annotated, Literal
from uuid import uuid4

from fastapi import APIRouter, Depends, status
from pydantic import BaseModel, Field, model_validator
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from .db import get_session
from .models import PlasticPledgeRecord, PlantedTreeRecord
from .problems import _can_moderate, _error, no_phone_number
from .ratelimit import board_limiter
from .security import get_current_user, get_optional_user

router = APIRouter(prefix="/api/v1")
Me = Annotated[dict, Depends(get_current_user)]
Viewer = Annotated[dict | None, Depends(get_optional_user)]
Db = Annotated[Session, Depends(get_session)]

Species = Literal["neem", "pungai", "naval", "tamarind", "jackfruit", "palmyra", "banyan", "peepal", "moringa", "mango", "other"]
# One account cannot run the district total up on its own.
MOST_PER_PERSON = 500


class NewTrees(BaseModel):
    species: Species
    count: int = Field(ge=1, le=100)
    town: str = Field(min_length=2, max_length=80)
    place: str = Field(max_length=120)

    @model_validator(mode="after")
    def tidy(self):
        self.place, self.town = self.place.strip(), self.town.strip()
        if len(self.place) < 3:
            raise ValueError("Write where you planted, such as a school or a road.")
        return self


class Trees(BaseModel):
    id: str
    species: str
    count: int
    town: str
    place: str
    mine: bool
    created_at: datetime


class Green(BaseModel):
    trees: int
    pledges: int
    pledged: bool
    my_trees: int
    recent: list[Trees]


def green(session: Session, viewer: dict | None) -> Green:
    me = viewer["id"] if viewer else None
    total = lambda *where: session.scalar(select(func.coalesce(func.sum(PlantedTreeRecord.count), 0)).where(*where))
    rows = session.scalars(select(PlantedTreeRecord).order_by(PlantedTreeRecord.created_at.desc()).limit(50))
    return Green(
        trees=total(), my_trees=total(PlantedTreeRecord.user_id == me) if me else 0,
        pledges=session.scalar(select(func.count()).select_from(PlasticPledgeRecord)),
        pledged=me is not None and session.get(PlasticPledgeRecord, me) is not None,
        recent=[Trees(**{f: getattr(t, f) for f in ("id", "species", "count", "town", "place", "created_at")}, mine=t.user_id == me) for t in rows])


@router.get("/green", response_model=Green)
def green_home(viewer: Viewer, session: Db) -> Green:
    return green(session, viewer)


@router.post("/green/trees", response_model=Green, status_code=status.HTTP_201_CREATED, dependencies=[Depends(board_limiter)])
def add_trees(payload: NewTrees, user: Me, session: Db) -> Green:
    no_phone_number(payload.place)
    if green(session, user).my_trees + payload.count > MOST_PER_PERSON:
        raise _error(409, "too_many", "That is more than one account can record. Ask us to list your drive as an event.")
    session.add(PlantedTreeRecord(id=str(uuid4()), user_id=user["id"], **payload.model_dump()))
    session.commit()
    return green(session, user)


@router.delete("/green/trees/{tree_id}", response_model=Green)
def remove_trees(tree_id: str, user: Me, session: Db) -> Green:
    row = session.get(PlantedTreeRecord, tree_id)
    if row is None or (row.user_id != user["id"] and not _can_moderate(user)):
        raise _error(404, "not_found", "This entry is not here any more.")
    session.delete(row)
    session.commit()
    return green(session, user)


@router.put("/green/pledge", response_model=Green)
def pledge(user: Me, session: Db) -> Green:
    session.merge(PlasticPledgeRecord(user_id=user["id"], created_at=datetime.now(UTC)))
    session.commit()
    return green(session, user)


@router.delete("/green/pledge", response_model=Green)
def take_back_pledge(user: Me, session: Db) -> Green:
    session.execute(delete(PlasticPledgeRecord).where(PlasticPledgeRecord.user_id == user["id"]))
    session.commit()
    return green(session, user)
