from sqlalchemy import Numeric, String, false, func, literal, select, union_all
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Artist, Invoice, Track


def main() -> None:
    tracks_by_album = (
        select(
            Track.album_id,
            func.count().label("track_count"),
            func.min(Track.milliseconds).label("shortest_ms"),
            func.max(Track.milliseconds).label("longest_ms"),
            func.avg(Track.milliseconds).label("average_ms"),
            func.sum(Track.milliseconds).label("total_ms"),
        )
        .where(Track.album_id.is_not(None))
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(5)
    )
    invoices_by_country_and_city = (
        select(
            Invoice.billing_country,
            Invoice.billing_city,
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("invoice_total"),
        )
        .group_by(Invoice.billing_country, Invoice.billing_city)
        .order_by(Invoice.billing_country, Invoice.billing_city)
        .limit(5)
    )
    invoice_month = func.date_trunc("month", Invoice.invoice_date)
    invoices_by_month = (
        select(
            invoice_month.label("invoice_month"),
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("invoice_total"),
        )
        .group_by(invoice_month)
        .order_by(invoice_month)
        .limit(5)
    )

    sample = union_all(
        select(
            literal("food", type_=String()).label("category"),
            literal(10, type_=Numeric()).label("amount"),
        ),
        select(
            literal(None, type_=String()),
            literal(5, type_=Numeric()),
        ),
        select(
            literal(None, type_=String()),
            literal(7, type_=Numeric()),
        ),
        select(
            literal("food", type_=String()),
            literal(2, type_=Numeric()),
        ),
        select(
            literal("empty", type_=String()),
            literal(None, type_=Numeric()),
        ),
        select(
            literal("empty", type_=String()),
            literal(None, type_=Numeric()),
        ),
    ).cte("sample")
    null_groups = (
        select(
            sample.c.category,
            func.count().label("row_count"),
            func.count(sample.c.amount).label("non_null_amounts"),
            func.sum(sample.c.amount).label("total"),
        )
        .group_by(sample.c.category)
        .order_by(sample.c.category.nulls_first())
    )
    empty_group_query = (
        select(
            Track.album_id,
            func.count().label("track_count"),
        )
        .where(false())
        .group_by(Track.album_id)
    )
    empty_aggregate_query = select(
        func.count().label("input_rows"),
        func.sum(Track.milliseconds).label("total_ms"),
    ).where(false())
    artists_by_album_and_track_count = (
        select(
            Artist.artist_id,
            Artist.name,
            func.count(func.distinct(Album.album_id)).label("album_count"),
            func.count(Track.track_id).label("track_count"),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .outerjoin(Track, Track.album_id == Album.album_id)
        .group_by(Artist.artist_id, Artist.name)
        .order_by(func.count(Track.track_id).desc(), Artist.artist_id)
        .limit(5)
    )
    albums_by_primary_key = (
        select(
            Album.album_id,
            Album.title,
            func.count(Track.track_id).label("track_count"),
        )
        .outerjoin(Track, Track.album_id == Album.album_id)
        .group_by(Album.album_id, Album.title)
        .order_by(Album.album_id)
        .limit(5)
    )

    with SessionLocal() as session:
        print("First five album groups with multiple aggregates:")
        for row in session.execute(tracks_by_album):
            print(row)

        print("\nFirst five country-city groups:")
        for row in session.execute(invoices_by_country_and_city):
            print(row)

        print("\nFirst five invoice-month groups:")
        for row in session.execute(invoices_by_month):
            print(row)

        print("\nNULL group keys and NULL aggregate values:")
        for row in session.execute(null_groups):
            print(row)

        print("\nGrouped query over an empty input:")
        print(session.execute(empty_group_query).all())
        print("\nUngrouped aggregate over an empty input:")
        print(session.execute(empty_aggregate_query).one())

        print("\nArtists grouped by album and track counts:")
        for row in session.execute(artists_by_album_and_track_count):
            print(row)

        print("\nAlbums grouped by their primary key and title:")
        for row in session.execute(albums_by_primary_key):
            print(row)


if __name__ == "__main__":
    main()
