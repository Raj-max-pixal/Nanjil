"""My documents: a private locker the server cannot open.

Everything is encrypted on the person's own device. The server keeps the
encrypted bytes and the document key, itself locked with a password that is
never sent here. Nobody running the service can read a document or its name.
"""

import re
from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, File, Form, HTTPException, Response, UploadFile, status
from pydantic import BaseModel, Field
from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from .db import get_session
from .models import VaultDocumentRecord, VaultRecord
from .ratelimit import vault_limiter
from .security import get_current_user

MAX_DOCUMENT_BYTES = 5 * 1024 * 1024
MAX_DOCUMENTS = 20
MAX_USER_BYTES = 30 * 1024 * 1024
# Leaves room for photos and everything else in a 1 GB database.
MAX_TOTAL_BYTES = 250 * 1024 * 1024
B64 = r"^[A-Za-z0-9+/]+={0,2}$"
router = APIRouter(prefix="/api/v1/vault")
User = Annotated[dict, Depends(get_current_user)]
Db = Annotated[Session, Depends(get_session)]


class VaultKey(BaseModel):
    salt: str = Field(pattern=B64, min_length=20, max_length=64)
    iterations: int = Field(ge=300_000, le=5_000_000)
    wrapped_key: str = Field(pattern=B64, min_length=60, max_length=200)


class VaultDocument(BaseModel):
    id: str
    meta: str
    size_bytes: int
    created_at: datetime


class Vault(BaseModel):
    key: VaultKey | None
    documents: list[VaultDocument]


def _error(code: int, key: str, message: str) -> HTTPException:
    return HTTPException(status_code=code, detail={"code": key, "message": message})


def _document(session: Session, user: dict, document_id: str) -> VaultDocumentRecord:
    record = session.get(VaultDocumentRecord, document_id)
    if record is None or record.user_id != user["id"]:
        raise _error(status.HTTP_404_NOT_FOUND, "document_not_found", "Document was not found.")
    return record


def _shape(r: VaultDocumentRecord) -> VaultDocument:
    return VaultDocument(id=r.id, meta=r.meta, size_bytes=r.size_bytes, created_at=r.created_at)


@router.get("", response_model=Vault)
def open_vault(user: User, session: Db, response: Response) -> Vault:
    response.headers["Cache-Control"] = "no-store"
    key = session.get(VaultRecord, user["id"])
    rows = session.scalars(select(VaultDocumentRecord).where(VaultDocumentRecord.user_id == user["id"])
                           .order_by(VaultDocumentRecord.created_at.desc()))
    return Vault(key=None if key is None else VaultKey(salt=key.salt, iterations=key.iterations, wrapped_key=key.wrapped_key),
                 documents=[_shape(r) for r in rows])


@router.post("", response_model=VaultKey, status_code=status.HTTP_201_CREATED)
def create_vault(payload: VaultKey, user: User, session: Db) -> VaultKey:
    # Never replaced: a new key would make existing documents unreadable.
    if session.get(VaultRecord, user["id"]) is not None:
        raise _error(status.HTTP_409_CONFLICT, "vault_exists", "Your locker is already set up. Unlock it instead.")
    session.add(VaultRecord(user_id=user["id"], **payload.model_dump()))
    session.commit()
    return payload


@router.delete("", status_code=status.HTTP_204_NO_CONTENT)
def delete_vault(user: User, session: Db) -> None:
    session.execute(delete(VaultDocumentRecord).where(VaultDocumentRecord.user_id == user["id"]))
    session.execute(delete(VaultRecord).where(VaultRecord.user_id == user["id"]))
    session.commit()


@router.post("/documents", response_model=VaultDocument, status_code=status.HTTP_201_CREATED, dependencies=[Depends(vault_limiter)])
def add_document(user: User, session: Db, id: Annotated[str, Form(max_length=36)],
                 meta: Annotated[str, Form(min_length=40, max_length=2000)],
                 data: Annotated[UploadFile, File()]) -> VaultDocument:
    if not re.fullmatch(r"[a-f0-9]{32}", id) or not re.fullmatch(B64, meta):
        raise _error(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_document", "This document could not be saved.")
    if session.get(VaultRecord, user["id"]) is None:
        raise _error(status.HTTP_409_CONFLICT, "vault_missing", "Set up your locker first.")
    body = data.file.read(MAX_DOCUMENT_BYTES + 1)
    if len(body) > MAX_DOCUMENT_BYTES:
        raise _error(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "document_too_large", "Choose a file under 5 MB.")
    if len(body) < 29:  # nonce, tag and at least one byte
        raise _error(status.HTTP_422_UNPROCESSABLE_ENTITY, "invalid_document", "This document could not be saved.")
    count, used = session.execute(
        select(func.count(), func.coalesce(func.sum(VaultDocumentRecord.size_bytes), 0))
        .where(VaultDocumentRecord.user_id == user["id"])).one()
    total = session.scalar(select(func.coalesce(func.sum(VaultDocumentRecord.size_bytes), 0)))
    if count >= MAX_DOCUMENTS or used + len(body) > MAX_USER_BYTES:
        raise _error(status.HTTP_409_CONFLICT, "vault_full", "Your locker is full. Delete a document to add another.")
    if total + len(body) > MAX_TOTAL_BYTES:
        raise _error(status.HTTP_409_CONFLICT, "storage_full", "Document storage is full right now. Please try later.")
    if session.get(VaultDocumentRecord, id) is not None:
        raise _error(status.HTTP_409_CONFLICT, "invalid_document", "This document could not be saved. Try again.")
    record = VaultDocumentRecord(id=id, user_id=user["id"], meta=meta, data=body, size_bytes=len(body))
    session.add(record)
    session.commit()
    return _shape(record)


@router.get("/documents/{document_id}")
def read_document(document_id: str, user: User, session: Db) -> Response:
    return Response(_document(session, user, document_id).data, media_type="application/octet-stream",
                    headers={"Cache-Control": "no-store", "X-Content-Type-Options": "nosniff"})


@router.delete("/documents/{document_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_document(document_id: str, user: User, session: Db) -> None:
    session.delete(_document(session, user, document_id))
    session.commit()
