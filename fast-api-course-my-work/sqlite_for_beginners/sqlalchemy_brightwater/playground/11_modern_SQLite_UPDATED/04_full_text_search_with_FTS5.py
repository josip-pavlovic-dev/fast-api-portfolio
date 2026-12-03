from sqlalchemy import create_engine, text


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")

    with engine.begin() as connection:
        fts5_available = connection.exec_driver_sql(
            "SELECT sqlite_compileoption_used('ENABLE_FTS5')"
        ).scalar_one()
        print("FTS5 available:", fts5_available)

        connection.exec_driver_sql("""
            CREATE TABLE products (
                product_id INTEGER PRIMARY KEY,
                product_name TEXT NOT NULL
            )
            """)
        connection.exec_driver_sql("""
            CREATE VIRTUAL TABLE product_search
            USING fts5(
                product_name,
                content='products',
                content_rowid='product_id'
            )
            """)
        connection.exec_driver_sql("""
            INSERT INTO products(product_id, product_name)
            VALUES
                (1, 'Copper Frying Pan'),
                (2, 'Teak Dining Table'),
                (3, 'Dinner Set'),
                (4, 'Copper Saucepan Set'),
                (5, 'Scented Candle')
            """)
        connection.exec_driver_sql("""
            INSERT INTO product_search(product_search)
            VALUES ('rebuild')
            """)

        or_search = text("""
            SELECT product_name
            FROM product_search
            WHERE product_search MATCH :query
            ORDER BY rank
            """)
        print("OR search:")
        for row in connection.execute(
            or_search,
            {"query": "copper OR teak"},
        ):
            print(tuple(row))

        print("Set search:")
        for row in connection.execute(
            or_search,
            {"query": "set"},
        ):
            print(tuple(row))

        print("Phrase search:")
        for row in connection.execute(
            or_search,
            {"query": '"Dinner Set"'},
        ):
            print(tuple(row))

        print("Prefix search:")
        for row in connection.execute(
            or_search,
            {"query": "copp*"},
        ):
            print(tuple(row))

        print("Highlight:")
        highlighted = connection.execute(
            text("""
                SELECT
                    highlight(product_search, 0, '[', ']') AS highlighted
                FROM product_search
                WHERE product_search MATCH :query
                """),
            {"query": "copper"},
        ).all()
        for row in highlighted:
            print(tuple(row))

    engine.dispose()


if __name__ == "__main__":
    main()
