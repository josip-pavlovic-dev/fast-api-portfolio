from sqlalchemy import create_engine, text
from sqlalchemy.exc import IntegrityError


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")

    with engine.connect() as connection:
        sqlite_version = connection.execute(
            text("SELECT sqlite_version()")
        ).scalar_one()
        print("SQLite version:", sqlite_version)

        storage_classes = connection.execute(
            text("""
                SELECT
                    typeof(:integer_value) AS integer_class,
                    typeof(:real_value) AS real_class,
                    typeof(:text_value) AS text_class,
                    typeof(:null_value) AS null_class,
                    typeof(:blob_value) AS blob_class
                """),
            {
                "integer_value": 42,
                "real_value": 4.2,
                "text_value": "42",
                "null_value": None,
                "blob_value": b"\x00",
            },
        ).one()
        print("Storage classes:", tuple(storage_classes))

        connection.exec_driver_sql("DROP TABLE IF EXISTS temp.tloose")
        connection.exec_driver_sql("CREATE TEMP TABLE tloose (n INTEGER)")
        connection.execute(
            text("INSERT INTO tloose (n) VALUES (:n)"),
            [{"n": 1}, {"n": "2"}, {"n": "three"}],
        )
        connection.commit()

        print("Obicna tabela:")
        loose_rows = connection.execute(
            text("SELECT n, typeof(n) AS storage_class " "FROM tloose")
        ).all()
        for row in loose_rows:
            print(tuple(row))
        connection.commit()

        connection.exec_driver_sql("DROP TABLE IF EXISTS temp.tstrict")
        connection.exec_driver_sql("CREATE TEMP TABLE tstrict (n INTEGER) STRICT")
        connection.execute(
            text("INSERT INTO tstrict (n) VALUES (:n)"),
            [{"n": 3}, {"n": "2"}, {"n": 42.0}],
        )
        connection.commit()

        print("STRICT INTEGER tabela:")
        integer_rows = connection.execute(
            text("SELECT n, typeof(n) AS storage_class " "FROM tstrict")
        ).all()
        for row in integer_rows:
            print(tuple(row))
        connection.commit()

        try:
            connection.execute(
                text("INSERT INTO tstrict (n) VALUES (:n)"),
                {"n": "three"},
            )
            connection.commit()
        except IntegrityError as exc:
            connection.rollback()
            print("Odbijen tekst 'three':", exc.orig)

        try:
            connection.execute(
                text("INSERT INTO tstrict (n) VALUES (:n)"),
                {"n": 42.5},
            )
            connection.commit()
        except IntegrityError as exc:
            connection.rollback()
            print("Odbijen REAL 42.5:", exc.orig)

        connection.exec_driver_sql("DROP TABLE IF EXISTS temp.price_test")
        connection.exec_driver_sql("CREATE TEMP TABLE price_test (price REAL) STRICT")
        connection.execute(
            text("INSERT INTO price_test (price) VALUES (:price)"),
            [{"price": 9.99}, {"price": 10}, {"price": "10"}],
        )
        connection.commit()

        print("STRICT REAL tabela:")
        real_rows = connection.execute(
            text("SELECT price, typeof(price) AS storage_class " "FROM price_test")
        ).all()
        for row in real_rows:
            print(tuple(row))
        connection.commit()

        try:
            connection.execute(
                text("INSERT INTO price_test (price) " "VALUES (:price)"),
                {"price": "ten"},
            )
            connection.commit()
        except IntegrityError as exc:
            connection.rollback()
            print("Odbijen tekst 'ten':", exc.orig)

    engine.dispose()


if __name__ == "__main__":
    main()
