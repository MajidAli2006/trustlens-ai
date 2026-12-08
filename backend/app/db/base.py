from __future__ import annotations

from collections.abc import Iterator
from contextlib import contextmanager

from sqlalchemy import create_engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker


class Base(DeclarativeBase):
    """Declarative base for the ORM row types."""


class Database:
    """Owns the SQLAlchemy engine and hands out short-lived sessions.

    Created only when a database URL is configured. SQLite is opened with
    ``check_same_thread`` off because FastAPI runs sync endpoints across a
    thread pool; each operation still uses its own session.
    """

    def __init__(self, url: str) -> None:
        # For SQLite, allow cross-thread use (sync endpoints run in a thread
        # pool) and wait up to 15s for a competing writer instead of failing
        # immediately with "database is locked". SQLite is single-node only.
        connect_args = (
            {"check_same_thread": False, "timeout": 15.0}
            if url.startswith("sqlite")
            else {}
        )
        self._engine = create_engine(url, future=True, connect_args=connect_args)
        self._sessions = sessionmaker(
            bind=self._engine, expire_on_commit=False, future=True
        )

    def create_all(self) -> None:
        Base.metadata.create_all(self._engine)

    @contextmanager
    def session(self) -> Iterator[Session]:
        session = self._sessions()
        try:
            yield session
            session.commit()
        except Exception:
            session.rollback()
            raise
        finally:
            session.close()
