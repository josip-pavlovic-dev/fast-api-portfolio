from sqlalchemy import text
from sqlalchemy_postgresql_brightwater.db.database import engine


def main() -> None:
    with engine.connect() as connection:
        product_count = connection.scalar(text("SELECT COUNT(*) FROM public.products"))
        print("Broj Brightwater proizvoda:", product_count)


if __name__ == "__main__":
    main()
