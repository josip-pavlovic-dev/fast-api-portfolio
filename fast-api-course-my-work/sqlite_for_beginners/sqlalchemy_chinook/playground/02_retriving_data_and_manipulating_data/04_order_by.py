from sqlalchemy import select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Customer, Track


def main() -> None:
    with SessionLocal() as session:
        longest_tracks = (
            select(Track.track_id, Track.name, Track.milliseconds)
            .order_by(Track.milliseconds.desc(), Track.track_id.asc())
            .limit(10)
        )
        for row in session.execute(longest_tracks):
            print(row)

        companies_nulls_last = (
            select(Customer.customer_id, Customer.company)
            .order_by(Customer.company.asc().nulls_last(), Customer.customer_id)
            .limit(15)
        )
        for company_row in session.execute(companies_nulls_last):
            print(company_row)


if __name__ == "__main__":
    main()
