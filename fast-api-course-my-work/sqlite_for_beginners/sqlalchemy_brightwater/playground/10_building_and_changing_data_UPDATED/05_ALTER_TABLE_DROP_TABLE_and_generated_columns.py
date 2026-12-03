from sqlalchemy import (
    REAL,
    Integer,
    Text,
    create_engine,
    text,
)
from sqlalchemy.orm import (
    DeclarativeBase,
    Mapped,
    mapped_column,
)


class PracticeBase(DeclarativeBase):
    pass


class GiftCard(PracticeBase):
    __tablename__ = "gift_cards"

    card_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    code: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    balance: Mapped[float] = mapped_column(
        REAL,
        nullable=False,
        server_default=text("0"),
    )


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")

    PracticeBase.metadata.create_all(engine)

    with engine.begin() as connection:
        connection.exec_driver_sql("""
            INSERT INTO gift_cards (code, balance)
            VALUES ('BW-GC-0001', 30)
            """)

        print("Šema pre promene:")
        print(connection.exec_driver_sql("PRAGMA table_info(gift_cards)").all())

        connection.exec_driver_sql("""
            ALTER TABLE gift_cards
            ADD COLUMN status TEXT NOT NULL DEFAULT 'Active'
            """)

        connection.exec_driver_sql("""
            ALTER TABLE gift_cards
            RENAME COLUMN code TO card_code
            """)

        print("Postojeći red posle ALTER TABLE:")
        print(connection.exec_driver_sql("""
                SELECT card_id, card_code, balance, status
                FROM gift_cards
                """).all())

        print("Šema posle promene:")
        print(connection.exec_driver_sql("PRAGMA table_info(gift_cards)").all())

        connection.exec_driver_sql("""
            CREATE TEMP TABLE price_check (
                product_id INTEGER PRIMARY KEY,
                unit_price REAL,
                unit_cost REAL,
                margin REAL
                    GENERATED ALWAYS AS (unit_price - unit_cost) STORED
            )
            """)
        connection.exec_driver_sql("""
            INSERT INTO price_check (product_id, unit_price, unit_cost)
            VALUES (1, 39.99, 16.88)
            """)
        print(
            "Generisana STORED vrednost:",
            connection.exec_driver_sql("SELECT * FROM price_check").all(),
        )

        try:
            connection.exec_driver_sql("""
                UPDATE price_check
                SET margin = 10
                WHERE product_id = 1
                """)
        except Exception as exc:
            print("Pokušaj ručne izmene margin-a:", exc)

        connection.exec_driver_sql("""
            UPDATE price_check
            SET unit_cost = 15
            WHERE product_id = 1
            """)
        print(
            "Posle promene izvora:",
            connection.exec_driver_sql("SELECT * FROM price_check").all(),
        )

        connection.exec_driver_sql("""
            CREATE TEMP TABLE price_test (
                product_id INTEGER PRIMARY KEY,
                unit_price REAL,
                price_with_tax REAL
                    GENERATED ALWAYS AS (
                        ROUND(unit_price * 1.08, 2)
                    ) STORED
            )
            """)
        connection.exec_driver_sql("""
            INSERT INTO price_test (product_id, unit_price)
            VALUES (1, 100), (2, 29.99)
            """)
        print(
            "Generisana cena sa porezom:",
            connection.exec_driver_sql("SELECT * FROM price_test").all(),
        )

    with engine.begin() as connection:
        connection.exec_driver_sql("DROP TABLE price_check")
        print(
            "Posle DROP TABLE:",
            connection.exec_driver_sql("""
                SELECT name
                FROM sqlite_temp_schema
                WHERE type = 'table' AND name = 'price_check'
                """).all(),
        )
        connection.exec_driver_sql("""
            CREATE TEMP TABLE price_check (
                product_id INTEGER PRIMARY KEY,
                unit_price REAL,
                unit_cost REAL,
                margin REAL
                    GENERATED ALWAYS AS (unit_price - unit_cost) STORED
            )
            """)
        connection.exec_driver_sql("""
            INSERT INTO price_check (product_id, unit_price, unit_cost)
            VALUES (1, 39.99, 16.88)
            """)

        connection.exec_driver_sql("DROP TABLE price_check")
        connection.exec_driver_sql("""
            CREATE TEMP TABLE price_check (
                product_id INTEGER PRIMARY KEY,
                unit_price REAL,
                unit_cost REAL,
                margin REAL
                    GENERATED ALWAYS AS (unit_price - unit_cost) STORED
            )
            """)

    engine.dispose()


if __name__ == "__main__":
    main()
