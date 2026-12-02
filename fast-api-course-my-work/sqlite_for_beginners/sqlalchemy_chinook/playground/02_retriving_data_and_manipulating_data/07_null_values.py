from sqlalchemy import func, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Customer, Track


def main() -> None:
    missing_composer = (
        select(Track.track_id, Track.name, Track.composer)
        .where(Track.composer.is_(None))
        .order_by(Track.track_id)
        .limit(5)
    )
    composer_counts = select(
        func.count().label("all_tracks"),
        func.count(Track.composer).label("tracks_with_composer"),
    )
    missing_company = (
        select(Customer.customer_id, Customer.first_name, Customer.company)
        .where(Customer.company.is_(None))
        .order_by(Customer.customer_id)
        .limit(5)
    )

    with SessionLocal() as session:
        print("Tracks with an unknown composer:")
        for row in session.execute(missing_composer):
            print(row)
        print("Track counts:", session.execute(composer_counts).one())
        print("Customers with no company:")
        for row in session.execute(missing_company):
            print(row)


if __name__ == "__main__":
    main()
