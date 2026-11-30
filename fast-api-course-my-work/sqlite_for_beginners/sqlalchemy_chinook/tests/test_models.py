from datetime import datetime
from decimal import Decimal
from pathlib import Path
import sqlite3

import pytest
from sqlalchemy import create_engine, event, inspect, insert, select
from sqlalchemy.engine import URL
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session, configure_mappers

from sqlalchemy_chinook.db.base import Base
from sqlalchemy_chinook.db.database import engine
from sqlalchemy_chinook.models import (
    Album,
    Artist,
    Customer,
    Employee,
    Invoice,
    InvoiceItem,
    MediaType,
    Playlist,
    PlaylistTrack,
    Track,
)


def test_models_match_read_only_chinook_schema() -> None:
    reference = Path(__file__).resolve().parents[2] / "chinook/chinook.db"
    url = URL.create(
        "sqlite+pysqlite",
        database=reference.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )
    reference_engine = create_engine(url)
    try:
        configure_mappers()
        inspector = inspect(reference_engine)
        assert set(inspector.get_table_names()) == set(Base.metadata.tables)

        for name, table in Base.metadata.tables.items():
            actual_columns = {column["name"]: column for column in inspector.get_columns(name)}
            assert set(actual_columns) == set(table.columns.keys())
            for column in table.columns:
                actual = actual_columns[column.name]
                assert str(actual["type"]) == str(column.type)
                assert actual["nullable"] == column.nullable

            assert inspector.get_pk_constraint(name)["constrained_columns"] == [
                column.name for column in table.primary_key.columns
            ]
            if table.primary_key.name is not None:
                with reference_engine.connect() as connection:
                    ddl = connection.exec_driver_sql(
                        "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
                        (name,),
                    ).scalar_one()
                assert f"[{table.primary_key.name}]" in ddl
            actual_fks = {
                (tuple(fk["constrained_columns"]), fk["referred_table"], tuple(fk["referred_columns"]))
                for fk in inspector.get_foreign_keys(name)
            }
            model_fks = {
                (
                    tuple(column.name for column in fk.columns),
                    fk.referred_table.name,
                    tuple(element.column.name for element in fk.elements),
                )
                for fk in table.foreign_key_constraints
            }
            assert actual_fks == model_fks
            assert {index["name"] for index in inspector.get_indexes(name)} == {
                index.name for index in table.indexes
            }
    finally:
        reference_engine.dispose()


def test_relationships_and_types_in_memory() -> None:
    memory_engine = create_engine("sqlite:///:memory:")

    @event.listens_for(memory_engine, "connect")
    def enable_foreign_keys(dbapi_connection, _) -> None:
        dbapi_connection.execute("PRAGMA foreign_keys=ON")

    try:
        Base.metadata.create_all(memory_engine)
        with Session(memory_engine) as session:
            artist = Artist(name="Artist")
            album = Album(title="Album", artist=artist)
            track = Track(
                name="Song",
                album=album,
                media_type=MediaType(name="Audio"),
                milliseconds=1000,
                unit_price=Decimal("0.99"),
            )
            manager = Employee(first_name="Ana", last_name="Manager")
            employee = Employee(first_name="Mira", last_name="Agent", manager=manager)
            customer = Customer(first_name="Ivo", last_name="Buyer", email="a@example.test", support_rep=employee)
            invoice = Invoice(customer=customer, invoice_date=datetime(2026, 1, 1), total=Decimal("0.99"))
            item = InvoiceItem(invoice=invoice, track=track, unit_price=Decimal("0.99"), quantity=1)
            entry = PlaylistTrack(playlist=Playlist(name="Playlist"), track=track)
            session.add_all([item, entry])
            session.commit()
            session.expire_all()

            stored_track = session.scalars(select(Track)).one()
            assert stored_track.album is not None
            assert stored_track.album.artist.name == "Artist"
            assert stored_track.playlist_entries[0].playlist.name == "Playlist"
            support_rep = stored_track.invoice_items[0].invoice.customer.support_rep
            assert support_rep is not None
            assert support_rep.manager is not None
            assert support_rep.manager.first_name == "Ana"
            assert stored_track.unit_price == Decimal("0.99")
            assert stored_track.invoice_items[0].invoice.invoice_date == datetime(2026, 1, 1)
    finally:
        memory_engine.dispose()


def test_read_only_url_blocks_writes_and_does_not_create_missing_file(tmp_path: Path) -> None:
    database = tmp_path / "practice.db"
    with sqlite3.connect(database) as connection:
        connection.execute("CREATE TABLE artists (ArtistId INTEGER PRIMARY KEY, Name TEXT)")

    test_engine = create_engine(engine.url.set(database=database.as_uri()))
    try:
        with Session(test_engine) as session:
            assert session.scalars(select(Artist)).all() == []
            with pytest.raises(OperationalError, match="readonly"):
                session.execute(insert(Artist).values(name="not saved"))
            session.rollback()
    finally:
        test_engine.dispose()

    missing = tmp_path / "missing.db"
    missing_engine = create_engine(engine.url.set(database=missing.as_uri()))
    try:
        with pytest.raises(OperationalError):
            with missing_engine.connect():
                pass
        assert not missing.exists()
    finally:
        missing_engine.dispose()
