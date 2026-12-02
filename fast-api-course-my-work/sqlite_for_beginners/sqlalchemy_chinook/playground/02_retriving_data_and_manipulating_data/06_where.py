from sqlalchemy import or_, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Customer, Track


def main() -> None:
    album_tracks = (
        select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
        .where(
            or_(Track.album_id == 1, Track.album_id == 2),
            Track.milliseconds > 240_000,
        )
        .order_by(Track.album_id, Track.track_id)
        .limit(10)
    )
    brazilian_customers = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .where(Customer.country == "Brazil")
        .order_by(Customer.last_name, Customer.customer_id)
        .limit(5)
    )
    customers_by_name_prefix = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .where(Customer.first_name.like("A%"))
        .order_by(Customer.first_name, Customer.customer_id)
        .limit(5)
    )

    with SessionLocal() as session:
        for track_row in session.execute(album_tracks):
            print(track_row)
        for customer_row in session.execute(brazilian_customers):
            print(customer_row)
        for matching_customer_row in session.execute(customers_by_name_prefix):
            print(matching_customer_row)


if __name__ == "__main__":
    main()
