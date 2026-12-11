from sqlalchemy import case, func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Artist, Customer, Invoice, Track


def main() -> None:
    customer_counts = select(
        func.count().label("customer_rows"),
        func.count(Customer.company).label("non_null_companies"),
        func.count(func.distinct(Customer.country)).label("distinct_countries"),
    ).select_from(Customer)
    invoice_counts = select(
        func.count().label("invoice_rows"),
        func.count(Invoice.total).label("totals_present"),
        func.count(func.distinct(Invoice.total)).label("distinct_totals"),
    ).select_from(Invoice)
    tracks_by_album = (
        select(
            Track.album_id,
            func.count().label("track_rows"),
            func.count(Track.track_id).label("track_ids"),
        )
        .group_by(Track.album_id)
        .order_by(func.count().desc(), Track.album_id)
        .limit(5)
    )
    conditional_invoice_counts = select(
        func.count().label("all_invoice_rows"),
        func.count().filter(Invoice.total >= 10).label("invoices_at_least_10"),
        func.count(case((Invoice.total >= 10, 1))).label("case_count"),
    ).select_from(Invoice)
    artist_album_summary = (
        select(
            func.count().label("joined_rows"),
            func.count(Album.album_id).label("matched_albums"),
            func.count(func.distinct(Artist.artist_id)).label("distinct_artists"),
            func.count()
            .filter(Album.album_id.is_(None))
            .label("artists_without_albums"),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
    )
    artists_without_albums = (
        select(
            Artist.artist_id,
            Artist.name,
            func.count().label("joined_rows"),
            func.count(Album.album_id).label("album_count"),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .group_by(Artist.artist_id, Artist.name)
        .having(func.count(Album.album_id) == 0)
        .order_by(Artist.artist_id)
        .limit(10)
    )
    country_city_pairs = (
        select(Invoice.billing_country, Invoice.billing_city)
        .distinct()
        .subquery("country_city_pairs")
    )
    distinct_pair_count = select(func.count()).select_from(country_city_pairs)

    with SessionLocal() as session:
        print("Kupci, popunjena polja company i različite države:")
        print(session.execute(customer_counts).one())

        print("\nRačuni, popunjeni iznosi i različiti iznosi:")
        print(session.execute(invoice_counts).one())

        print("\nPet albuma sa najviše numera:")
        for album_row in session.execute(tracks_by_album):
            print(album_row)

        print("\nUslovno brojanje računa:")
        print(session.execute(conditional_invoice_counts).one())

        print("\nBrojanje redova i poklapanja posle LEFT JOIN-a:")
        print(session.execute(artist_album_summary).one())

        print("\nPrvih deset izvođača bez albuma:")
        for artist_row in session.execute(artists_without_albums):
            print(artist_row)

        print("\nRazličiti parovi države i grada:")
        print(session.scalar(distinct_pair_count))


if __name__ == "__main__":
    main()
