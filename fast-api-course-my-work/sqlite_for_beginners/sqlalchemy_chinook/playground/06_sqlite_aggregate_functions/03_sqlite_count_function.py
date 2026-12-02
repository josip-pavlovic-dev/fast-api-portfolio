from sqlalchemy import func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Artist, Customer, Invoice, Track


def main() -> None:
    customer_counts = select(
        func.count().label("customers"),
        func.count(Customer.company).label("customers_with_company"),
        func.count(func.distinct(Customer.country)).label("distinct_countries"),
    )
    invoice_counts = select(
        func.count().label("invoices"),
        func.count(Invoice.total).label("totals_present"),
        func.count(func.distinct(Invoice.total)).label("distinct_totals"),
    )
    tracks_by_album = (
        select(
            Track.album_id,
            func.count(Track.track_id).label("track_count"),
        )
        .group_by(Track.album_id)
        .order_by(func.count(Track.track_id).desc(), Track.album_id)
        .limit(10)
    )
    left_join_counts = (
        select(
            Artist.artist_id,
            Artist.name,
            func.count().label("joined_rows"),
            func.count(Album.album_id).label("matched_albums"),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .group_by(Artist.artist_id, Artist.name)
        .having(func.count(Album.album_id) == 0)
        .order_by(Artist.artist_id)
    )
    pairs = (
        select(Invoice.billing_country, Invoice.billing_city)
        .distinct()
        .subquery("country_city_pairs")
    )
    distinct_pairs_count = select(func.count()).select_from(pairs)
    sample = union_all(
        select(literal(None).label("value")),
        select(literal(None)),
        select(literal(0)),
    ).cte("sample")
    null_counts = select(
        func.count().label("rows"),
        func.count(sample.c.value).label("non_null_values"),
    )

    with SessionLocal() as session:
        print("Customers, populated company values, and countries:")
        print(session.execute(customer_counts).one())

        print("Invoices, populated totals, and distinct total values:")
        print(session.execute(invoice_counts).one())

        print("First ten album groups, ordered by track count:")
        for row in session.execute(tracks_by_album):
            print(row)

        print("Artists without albums: COUNT(*) includes the LEFT JOIN row")
        for artist_row in session.execute(left_join_counts):
            print(artist_row)

        print("Distinct country-city pairs:", session.scalar(distinct_pairs_count))
        print("Rows versus non-NULL values in a CTE:")
        print(session.execute(null_counts).one())


if __name__ == "__main__":
    main()
