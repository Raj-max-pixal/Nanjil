"""Work out which database to use, and move the data once when it changes.

Prints the connection URL for the rest of the start command, and nothing else.

``NEW_DATABASE_URL`` (optional) names the database to move to. On the first
start with it set, every table is copied from ``DATABASE_URL`` in one
transaction and checked. From then on only the new database is used, so the old
one can be deleted. If anything goes wrong this exits with an error: Render then
keeps the previous version running, and no data is changed in the old database.
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
from urllib.parse import urlsplit, urlunsplit

import psycopg
from psycopg import sql
from sqlalchemy import create_engine, func, inspect, select, text

DATABASE_NAME = "namma_kumari"
MARKER = "database_moves"


def prepare_database(database_url: str) -> str:
    """Create the logical database when needed and return its connection URL."""
    if database_url.startswith("sqlite"):
        return database_url

    with psycopg.connect(database_url, autocommit=True) as connection:
        exists = connection.execute(
            "SELECT 1 FROM pg_database WHERE datname = %s",
            (DATABASE_NAME,),
        ).fetchone()
        if exists is None:
            connection.execute(
                sql.SQL("CREATE DATABASE {}").format(sql.Identifier(DATABASE_NAME))
            )

    parsed = urlsplit(database_url)
    return urlunsplit(parsed._replace(path=f"/{DATABASE_NAME}"))


def clean_url(value: str) -> str:
    """Accept what people really paste, such as ``psql 'postgresql://...'``."""
    value = value.strip()
    if not value or value.startswith("sqlite"):
        return value
    found = re.search(r"postgres(?:ql)?://[^\s'\"]+", value)
    if not found:
        # Never echo the value: it may contain a password.
        raise SystemExit("NEW_DATABASE_URL must be a postgresql:// address.")
    if "****" in found.group():
        raise SystemExit("NEW_DATABASE_URL has a hidden password. Show the password in Neon, then copy again.")
    return found.group()


def _engine(url: str):
    for prefix in ("postgresql://", "postgres://"):
        if url.startswith(prefix):
            url = "postgresql+psycopg://" + url[len(prefix):]
    return create_engine(url)


def _migrate(url: str) -> None:
    # stdout belongs to the connection URL, so Alembic output goes to stderr.
    subprocess.run(
        [sys.executable, "-m", "alembic", "upgrade", "head"],
        env={**os.environ, "DATABASE_URL": url}, stdout=sys.stderr, check=True,
    )


def _parents_first(table, rows: list[dict]) -> list[dict]:
    """Order rows of a table that refers to itself, such as replies to comments."""
    links = [(fk.parent.name, fk.column.name) for fk in table.foreign_keys if fk.column.table is table]
    if not links:
        return rows
    child, parent = links[0]
    ordered, done, waiting = [], set(), rows
    while waiting:
        ready = [r for r in waiting if r[child] is None or r[child] in done]
        if not ready:
            raise RuntimeError(f"{table.name}: rows refer to a missing parent")
        ordered += ready
        done |= {r[parent] for r in ready}
        waiting = [r for r in waiting if r[parent] not in done]
    return ordered


def move_data(old_url: str, new_url: str) -> dict[str, int]:
    """Copy everything once. Returns the number of rows copied per table."""
    from . import models  # noqa: F401  (registers the tables)
    from .db import Base

    new = _engine(new_url)
    try:
        if inspect(new).has_table(MARKER):
            return {}
        _migrate(old_url)
        _migrate(new_url)
        old = _engine(old_url)
        copied: dict[str, int] = {}
        try:
            with old.connect() as source, new.begin() as target:
                for table in Base.metadata.sorted_tables:
                    if target.scalar(select(func.count()).select_from(table)):
                        raise RuntimeError(f"{table.name} in the new database is not empty")
                for table in Base.metadata.sorted_tables:
                    total = source.scalar(select(func.count()).select_from(table))
                    keys = list(table.primary_key.columns)
                    # Pictures and documents are large, so read those in small groups.
                    size = 10 if table.name in ("spot_photos", "vault_documents") else 500
                    if any(fk.column.table is table for fk in table.foreign_keys):
                        size = max(total, 1)
                    for start in range(0, total, size):
                        page = select(table).order_by(*keys).offset(start).limit(size)
                        rows = [dict(r) for r in source.execute(page).mappings()]
                        if rows:
                            target.execute(table.insert(), _parents_first(table, rows))
                    if target.scalar(select(func.count()).select_from(table)) != total:
                        raise RuntimeError(f"{table.name}: row counts differ after copying")
                    copied[table.name] = total
                target.execute(text(f"CREATE TABLE {MARKER} (moved_at TIMESTAMP NOT NULL, row_total INTEGER NOT NULL)"))
                target.execute(
                    text(f"INSERT INTO {MARKER} VALUES (CURRENT_TIMESTAMP, :n)"), {"n": sum(copied.values())}
                )
        finally:
            old.dispose()
        return copied
    finally:
        new.dispose()


def main() -> None:
    new_url = clean_url(os.environ.get("NEW_DATABASE_URL", ""))
    old_url = os.environ.get("DATABASE_URL", "sqlite:///./namma_kumari.sqlite3")
    if not new_url:
        print(prepare_database(old_url), end="")
        return

    engine = _engine(new_url)
    try:
        moved = inspect(engine).has_table(MARKER)
    finally:
        engine.dispose()
    if not moved:
        copied = move_data(prepare_database(old_url), new_url)
        print(f"Database moved: {sum(copied.values())} rows in {len(copied)} tables, checked.", file=sys.stderr)
        for name, count in copied.items():
            if count:
                print(f"  {name}: {count}", file=sys.stderr)
    print(new_url, end="")


if __name__ == "__main__":
    main()
