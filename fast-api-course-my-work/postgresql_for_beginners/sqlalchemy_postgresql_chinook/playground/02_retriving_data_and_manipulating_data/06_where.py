from sqlalchemy import and_, or_, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Customer


def main() -> None:
    albums = (
        select(Album.album_id, Album.title)
        .where(Album.artist_id == 1)
        .order_by(Album.album_id)
    )
    customers = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .where(Customer.country == "USA")
        .order_by(Customer.last_name, Customer.first_name, Customer.customer_id)
    )
    customers_in_selected_cities = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            Customer.country,
            Customer.city,
        )
        .where(
            and_(
                Customer.country == "USA",
                or_(Customer.city == "Boston", Customer.city == "New York"),
            )
        )
        .order_by(Customer.city, Customer.last_name, Customer.first_name)
    )
    albums_with_case_sensitive_prefix = (
        select(Album.album_id, Album.title)
        .where(Album.title.like("b%"))
        .order_by(Album.title, Album.album_id)
        .limit(10)
    )
    albums_with_case_insensitive_prefix = (
        select(Album.album_id, Album.title)
        .where(Album.title.ilike("b%"))
        .order_by(Album.title, Album.album_id)
        .limit(10)
    )

    with SessionLocal() as session:
        print(session.execute(albums).all())
        print(session.execute(customers).all())
        print(session.execute(customers_in_selected_cities).all())
        print(
            "LIKE 'b%':",
            session.execute(albums_with_case_sensitive_prefix).all(),
        )
        print(
            "ILIKE 'b%':",
            session.execute(albums_with_case_insensitive_prefix).all(),
        )


if __name__ == "__main__":
    main()
