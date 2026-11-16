"""Prepare the logical database used by Namma Kumari on a shared instance."""

from __future__ import annotations

import os
from urllib.parse import urlsplit, urlunsplit

import psycopg
from psycopg import sql


DATABASE_NAME = "namma_kumari"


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


def main() -> None:
    database_url = os.environ.get(
        "DATABASE_URL",
        "sqlite:///./namma_kumari.sqlite3",
    )
    print(prepare_database(database_url), end="")


if __name__ == "__main__":
    main()
