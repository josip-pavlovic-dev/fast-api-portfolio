from decimal import Decimal

from sqlalchemy import DateTime, Numeric, String, func, inspect, select
from sqlalchemy.orm import configure_mappers

from sqlalchemy_postgresql_chinook.db.base import Base
from sqlalchemy_postgresql_chinook.db.database import SessionLocal, engine
from sqlalchemy_postgresql_chinook.models import Album, Invoice, Track

IDENTITY_COLUMNS = {
    "artists": "artist_id",
    "albums": "album_id",
    "customers": "customer_id",
    "employees": "employee_id",
    "genres": "genre_id",
    "invoice_items": "invoice_line_id",
    "invoices": "invoice_id",
    "media_types": "media_type_id",
    "playlists": "playlist_id",
    "tracks": "track_id",
}


def test_models_match_postgresql_chinook_schema() -> None:
    configure_mappers()
    inspector = inspect(engine)
    assert set(inspector.get_table_names()) == set(Base.metadata.tables)

    for table_name, table in Base.metadata.tables.items():
        actual_columns = {
            column["name"]: column for column in inspector.get_columns(table_name)
        }
        assert set(actual_columns) == set(table.columns.keys())

        for column in table.columns:
            actual = actual_columns[column.name]
            actual_type = actual["type"]
            assert isinstance(actual_type, type(column.type))
            if isinstance(column.type, String):
                assert isinstance(actual_type, String)
                assert actual_type.length == column.type.length
            elif isinstance(column.type, Numeric):
                assert isinstance(actual_type, Numeric)
                assert actual_type.precision == column.type.precision
                assert actual_type.scale == column.type.scale
            elif isinstance(column.type, DateTime):
                assert isinstance(actual_type, DateTime)
                assert actual_type.timezone == column.type.timezone
            assert actual["nullable"] == column.nullable

        assert inspector.get_pk_constraint(table_name)["constrained_columns"] == [
            column.name for column in table.primary_key.columns
        ]
        actual_foreign_keys = {
            (
                tuple(foreign_key["constrained_columns"]),
                foreign_key["referred_table"],
                tuple(foreign_key["referred_columns"]),
            )
            for foreign_key in inspector.get_foreign_keys(table_name)
        }
        model_foreign_keys = {
            (
                tuple(column.name for column in foreign_key.columns),
                foreign_key.referred_table.name,
                tuple(element.column.name for element in foreign_key.elements),
            )
            for foreign_key in table.foreign_key_constraints
        }
        assert actual_foreign_keys == model_foreign_keys
        assert {index["name"] for index in inspector.get_indexes(table_name)} == {
            index.name for index in table.indexes
        }

    for table_name, column_name in IDENTITY_COLUMNS.items():
        columns = {
            column["name"]: column for column in inspector.get_columns(table_name)
        }
        identity = columns[column_name].get("identity")
        assert identity is not None
        assert identity["always"] is False


def test_orm_reads_chinook_data_in_read_only_transactions() -> None:
    with SessionLocal() as session:
        assert session.connection().exec_driver_sql(
            "SHOW transaction_read_only"
        ).scalar_one() == "on"
        assert session.scalar(select(func.count()).select_from(Album)) == 347

        album = session.scalar(select(Album).order_by(Album.album_id).limit(1))
        assert album is not None
        assert album.artist is not None

        track = session.scalar(
            select(Track)
            .where(Track.album_id.is_not(None))
            .order_by(Track.track_id)
            .limit(1)
        )
        assert track is not None
        assert track.album is not None
        assert track.album.artist is not None
        assert isinstance(track.unit_price, Decimal)

        invoice = session.scalar(select(Invoice).order_by(Invoice.invoice_id).limit(1))
        assert invoice is not None
        assert invoice.total == Decimal("1.98")
