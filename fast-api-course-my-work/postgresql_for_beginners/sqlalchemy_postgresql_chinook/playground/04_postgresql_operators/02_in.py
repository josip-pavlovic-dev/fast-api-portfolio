from sqlalchemy import select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Customer, InvoiceItem, Track


def main() -> None:
    tracks_by_media_type = (
        select(Track.track_id, Track.name, Track.media_type_id)
        .where(Track.media_type_id.in_([1, 2]))
        .order_by(Track.name, Track.track_id)
        .limit(10)
    )
    customers_by_country = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            Customer.country,
        )
        .where(Customer.country.in_(["Brazil", "Canada"]))
        .order_by(Customer.country, Customer.last_name, Customer.customer_id)
        .limit(10)
    )
    tracks_on_first_invoice = (
        select(Track.track_id, Track.name)
        .where(
            Track.track_id.in_(
                select(InvoiceItem.track_id).where(InvoiceItem.invoice_id == 1)
            )
        )
        .order_by(Track.track_id)
    )

    with SessionLocal() as session:
        print("Medijski tipovi 1 i 2:", session.execute(tracks_by_media_type).all())
        print("Kupci iz Brazila i Kanade:", session.execute(customers_by_country).all())
        print("Stavke prve fakture:", session.execute(tracks_on_first_invoice).all())


if __name__ == "__main__":
    main()
