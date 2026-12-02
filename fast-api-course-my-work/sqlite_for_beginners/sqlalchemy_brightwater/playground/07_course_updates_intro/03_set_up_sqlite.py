from pathlib import Path
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def main() -> None:
    database_path = Path(
        "fast-api-course-my-work/sqlite_for_beginners/"
        "playground/databases/brightwater_practice.db"
    ).resolve()

    database_url = URL.create(
        "sqlite+pysqlite",
        database=database_path.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )
    engine = create_engine(database_url)

    with engine.connect() as connection:
        print(
            "SQLite u Python konekciji:",
            connection.scalar(text("SELECT sqlite_version()")),
        )
        result = connection.execute(
            text("SELECT store_name, city, state FROM stores ORDER BY store_name")
        )
        for store_name, city, state in result:
            print(store_name, city, state)

    engine.dispose()


if __name__ == "__main__":
    main()
