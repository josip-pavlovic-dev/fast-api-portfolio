from sqlalchemy import false, func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Artist, Invoice, Track


def main() -> None:
    invoice_summary = select(
        func.count().label("invoice_rows"),
        func.count(Invoice.total).label("totals_present"),
        func.sum(Invoice.total).label("total_sum"),
        func.avg(Invoice.total).label("average_total"),
        func.min(Invoice.total).label("minimum_total"),
        func.max(Invoice.total).label("maximum_total"),
    )
    invoices_by_country = (
        select(
            Invoice.billing_country,
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("invoice_total"),
        )
        .group_by(Invoice.billing_country)
        .order_by(Invoice.billing_country)
        .limit(10)
    )
    sample = union_all(
        select(literal(10).label("value")),
        select(literal(20)),
        select(literal(None)),
    ).cte("sample")
    sample_aggregates = select(
        func.count().label("rows"),
        func.count(sample.c.value).label("non_null_values"),
        func.sum(sample.c.value).label("total"),
        func.avg(sample.c.value).label("average"),
    )
    empty = select(literal(1).label("value")).where(false()).cte("empty")
    empty_aggregates = select(
        func.count().label("rows"),
        func.sum(empty.c.value).label("sum_value"),
        func.avg(empty.c.value).label("average"),
        func.total(empty.c.value).label("total"),
    )
    joined_counts = (
        select(
            func.count().label("track_album_pairs"),
            func.count(func.distinct(Track.track_id)).label("tracks"),
            func.count(func.distinct(Album.album_id)).label("albums"),
        )
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
    )
    artists_without_albums = (
        select(func.count())
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .where(Album.album_id.is_(None))
    )

    with SessionLocal() as session:
        print("Aggregate summary for invoices:")
        print(session.execute(invoice_summary).one())

        print("First ten country groups:")
        for row in session.execute(invoices_by_country):
            print(row)

        print("Aggregates over values 10, 20, and NULL:")
        print(session.execute(sample_aggregates).one())

        print("Aggregates over an empty input (SUM and TOTAL differ):")
        print(session.execute(empty_aggregates).one())

        print("Joined track-album rows, distinct tracks, and distinct albums:")
        print(session.execute(joined_counts).one())
        print("Artists without albums:", session.scalar(artists_without_albums))


if __name__ == "__main__":
    main()
