from sqlalchemy import text
from sqlalchemy_brightwater.db.database import engine


def main() -> None:
    with engine.connect() as connection:
        count = connection.scalar(text("SELECT COUNT(*) FROM products"))
        print(count)


if __name__ == "__main__":
    main()
