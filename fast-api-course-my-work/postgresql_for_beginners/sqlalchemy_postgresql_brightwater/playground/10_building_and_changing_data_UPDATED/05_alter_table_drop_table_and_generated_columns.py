from __future__ import annotations

from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Computed,
    Identity,
    MetaData,
    Numeric,
    Text,
    UniqueConstraint,
    create_engine,
    insert,
    text,
    update,
)
from sqlalchemy.engine import URL
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column
from sqlalchemy.pool import NullPool

database_url = URL.create(
    "postgresql+psycopg",
    database="sql_learning",
    query={"host": "/var/run/postgresql", "port": "5433"},
)


class Base(DeclarativeBase):
    metadata = MetaData()


class GiftCard(Base):
    __tablename__ = "lesson05_gift_cards"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_lesson05_gift_cards_balance",
        ),
        UniqueConstraint("code", name="uq_lesson05_gift_cards_code"),
        {"prefixes": ["TEMPORARY"]},
    )

    card_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=False),
        primary_key=True,
    )
    code: Mapped[str] = mapped_column(Text, nullable=False)
    balance: Mapped[Decimal] = mapped_column(
        Numeric(12, 2),
        nullable=False,
        server_default=text("0.00"),
    )


class PriceCheck(Base):
    __tablename__ = "lesson05_price_check"
    __table_args__ = {"prefixes": ["TEMPORARY"]}

    product_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
    )
    unit_price: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    unit_cost: Mapped[Decimal] = mapped_column(Numeric(10, 2), nullable=False)
    margin: Mapped[Decimal] = mapped_column(
        Numeric(12, 2),
        Computed("unit_price - unit_cost", persisted=True),
    )


def main() -> None:
    engine = create_engine(
        database_url,
        pool_pre_ping=True,
        poolclass=NullPool,
    )

    try:
        with engine.begin() as connection:
            database_name = connection.scalar(text("SELECT current_database()"))
            port = connection.scalar(text("SELECT current_setting('port')"))
            server_version_number = connection.scalar(
                text("SELECT current_setting('server_version_num')")
            )
            if (
                database_name != "sql_learning"
                or port != "5433"
                or server_version_number is None
                or int(server_version_number) < 180000
            ):
                raise RuntimeError(
                    "Primer ocekuje PostgreSQL 18+ u sql_learning na portu 5433; "
                    f"baza={database_name!r}, port={port!r}, "
                    f"server_version_num={server_version_number!r}."
                )

            print(
                "Ciljna PostgreSQL baza: "
                f"{database_name}, port: {port}, verzija: {server_version_number}"
            )
            Base.metadata.create_all(connection)

            initial_cards = connection.execute(
                insert(GiftCard).returning(
                    GiftCard.card_id,
                    GiftCard.code,
                    GiftCard.balance,
                ),
                [
                    {"code": "BW-GC-0501", "balance": Decimal("30.00")},
                    {"code": "BW-GC-0502", "balance": Decimal("45.00")},
                ],
            ).all()
            print("\nPocetne kartice:", [tuple(row) for row in initial_cards])

            connection.exec_driver_sql("""
                ALTER TABLE lesson05_gift_cards
                ADD COLUMN status text NOT NULL DEFAULT 'active'
                CHECK (status IN ('active', 'suspended', 'cancelled'))
                """)
            connection.exec_driver_sql("""
                ALTER TABLE lesson05_gift_cards
                ADD COLUMN expires_on date
                """)
            cards_with_status = connection.execute(text("""
                SELECT card_id, code, balance, status, expires_on
                FROM lesson05_gift_cards
                ORDER BY card_id
                """)).all()
            if any(row.status != "active" for row in cards_with_status):
                raise RuntimeError("Postojeci redovi nisu dobili status active.")
            print(
                "\nPostojeci redovi posle ADD COLUMN:",
                [tuple(row) for row in cards_with_status],
            )

            connection.exec_driver_sql("""
                ALTER TABLE lesson05_gift_cards
                RENAME COLUMN code TO card_code
                """)
            connection.exec_driver_sql("""
                ALTER TABLE lesson05_gift_cards
                RENAME TO lesson05_cards
                """)
            connection.exec_driver_sql("""
                ALTER TABLE lesson05_cards
                DROP COLUMN status RESTRICT
                """)
            renamed_cards = connection.execute(text("""
                SELECT card_id, card_code, balance, expires_on
                FROM lesson05_cards
                ORDER BY card_id
                """)).all()
            print(
                "\nKartice posle RENAME i DROP COLUMN:",
                [tuple(row) for row in renamed_cards],
            )

            inserted_prices = connection.execute(
                insert(PriceCheck).returning(
                    PriceCheck.product_id,
                    PriceCheck.unit_price,
                    PriceCheck.unit_cost,
                    PriceCheck.margin,
                ),
                [
                    {
                        "unit_price": Decimal("39.99"),
                        "unit_cost": Decimal("16.88"),
                    },
                    {
                        "unit_price": Decimal("34.50"),
                        "unit_cost": Decimal("15.22"),
                    },
                ],
            ).all()
            expected_margins = [Decimal("23.11"), Decimal("19.28")]
            if [row.margin for row in inserted_prices] != expected_margins:
                raise RuntimeError("Computed nije vratio ocekivane STORED margine.")
            print(
                "\nSQLAlchemy Computed STORED:", [tuple(row) for row in inserted_prices]
            )

            updated_margin = connection.execute(
                update(PriceCheck)
                .where(PriceCheck.product_id == inserted_prices[0].product_id)
                .values(unit_cost=Decimal("15.00"))
                .returning(PriceCheck.margin)
            ).scalar_one()
            if updated_margin != Decimal("24.99"):
                raise RuntimeError("Promena izvora nije azurirala margin.")
            print("STORED margin posle promene izvora:", updated_margin)

            connection.exec_driver_sql("""
                CREATE TEMP TABLE lesson05_virtual_price_check (
                    product_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                    unit_price numeric(10, 2) NOT NULL,
                    unit_cost numeric(10, 2) NOT NULL,
                    margin numeric(12, 2)
                        GENERATED ALWAYS AS (unit_price - unit_cost) VIRTUAL
                )
                """)
            connection.execute(
                text("""
                    INSERT INTO lesson05_virtual_price_check (unit_price, unit_cost)
                    VALUES (:unit_price, :unit_cost)
                    """),
                [
                    {
                        "unit_price": Decimal("50.00"),
                        "unit_cost": Decimal("20.00"),
                    }
                ],
            )
            virtual_margin = connection.scalar(text("""
                SELECT margin
                FROM lesson05_virtual_price_check
                WHERE product_id = 1
                """))
            if virtual_margin != Decimal("30.00"):
                raise RuntimeError("VIRTUAL generisana kolona nije izracunata.")
            print("PostgreSQL VIRTUAL kroz eksplicitni DDL:", virtual_margin)

            savepoint = connection.begin_nested()
            connection.exec_driver_sql("DROP TABLE lesson05_cards")
            after_drop = connection.scalar(
                text("SELECT to_regclass('pg_temp.lesson05_cards')")
            )
            if after_drop is not None:
                raise RuntimeError("DROP TABLE nije uklonio probnu tabelu.")
            savepoint.rollback()

            after_rollback = connection.scalar(
                text("SELECT to_regclass('pg_temp.lesson05_cards')")
            )
            if after_rollback is None:
                raise RuntimeError("ROLLBACK nije vratio probnu tabelu.")
            print("DROP TABLE je ponisten savepoint-om:", after_rollback)

            connection.exec_driver_sql("""
                DROP TABLE IF EXISTS
                    lesson05_virtual_price_check,
                    lesson05_price_check,
                    lesson05_cards,
                    lesson05_gift_cards
                """)
            print("\nPrivremene tabele su uklonjene.")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
