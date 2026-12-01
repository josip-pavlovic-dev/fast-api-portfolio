from pathlib import Path

from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from sqlalchemy.orm import sessionmaker


practice_database = (
    Path(__file__).resolve().parents[2] / "playground/databases/brightwater_practice.db"
)

database_url = URL.create(
    "sqlite+pysqlite",
    database=practice_database.as_uri(),
    query={"mode": "ro", "uri": "true"},
)

engine = create_engine(database_url)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=True)
