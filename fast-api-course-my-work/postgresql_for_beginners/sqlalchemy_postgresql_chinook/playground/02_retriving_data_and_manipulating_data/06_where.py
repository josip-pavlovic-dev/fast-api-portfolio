from sqlalchemy import select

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

    with SessionLocal() as session:
        print(session.execute(albums).all())
        print(session.execute(customers).all())


if __name__ == "__main__":
    main()
