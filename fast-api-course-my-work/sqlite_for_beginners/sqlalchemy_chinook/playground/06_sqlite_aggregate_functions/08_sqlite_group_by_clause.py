from sqlalchemy import false, func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Artist, Invoice, Track


def main() -> None:
    tracks_by_album = (
        select(
            Track.album_id,
            func.count(Track.track_id).label("track_count"),
            func.min(Track.milliseconds).label("shortest_milliseconds"),
            func.max(Track.milliseconds).label("longest_milliseconds"),
            func.avg(Track.milliseconds).label("average_milliseconds"),
        )
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(10)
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
        .limit(10)
    )
    invoices_by_month = (
        select(
            func.substr(Invoice.invoice_date, 1, 7).label("invoice_month"),
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("invoice_total"),
        )
        .group_by(func.substr(Invoice.invoice_date, 1, 7))
        .order_by(func.substr(Invoice.invoice_date, 1, 7))
    )
    sample = union_all(
        select(literal(None).label("category"), literal(1).label("amount")),
        select(literal(None), literal(2)),
        select(literal("music"), literal(3)),
    ).cte("sample")
    null_groups = (
        select(
            sample.c.category,
            func.count().label("row_count"),
            func.sum(sample.c.amount).label("total"),
        )
        .group_by(sample.c.category)
        .order_by(sample.c.category)
    )
    empty = (
        select(Track.album_id, func.count().label("track_count"))
        .where(false())
        .group_by(Track.album_id)
    )
    empty_without_grouping = select(func.count()).select_from(Track).where(false())
    albums_by_artist = (
        select(
            Artist.artist_id,
            Artist.name,
            func.count(Album.album_id).label("album_count"),
        )
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .group_by(Artist.artist_id, Artist.name)
        .order_by(Artist.artist_id)
        .limit(10)
    )

    with SessionLocal() as session:
        print("First ten album groups with multiple aggregates:")
        for row in session.execute(tracks_by_album):
            print(row)

        print("First ten country-city groups:")
        for row in session.execute(invoices_by_country_and_city):
            print(row)

        print("Invoice groups by year-month:")
        for row in session.execute(invoices_by_month):
            print(row)

        print("NULL group keys form one group:")
        for row in session.execute(null_groups):
            print(row)

        print("Grouped query over an empty input:", session.execute(empty).all())
        print(
            "Ungrouped aggregate over an empty input:",
            session.execute(empty_without_grouping).one(),
        )

        print("First ten artist groups, counting only matched albums:")
        for row in session.execute(albums_by_artist):
            print(row)


if __name__ == "__main__":
    main()
