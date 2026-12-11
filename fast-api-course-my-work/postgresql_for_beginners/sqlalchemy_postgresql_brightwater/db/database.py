from sqlalchemy import create_engine
from sqlalchemy.engine import URL
from sqlalchemy.orm import sessionmaker

database_url = URL.create(
    "postgresql+psycopg",
    database="brightwater_postgresql_practice",
    query={"host": "/var/run/postgresql", "port": "5433"},
)

engine = create_engine(
    database_url,
    connect_args={"options": "-c default_transaction_read_only=on"},
    pool_pre_ping=True,
)
SessionLocal = sessionmaker(bind=engine, autoflush=False, expire_on_commit=True)
