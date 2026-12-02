from sqlalchemy import func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Invoice, Track


def main() -> None:
    albums_with_18_to_20_tracks = (
        select(
            Track.album_id,
            func.count(Track.track_id).label("track_count"),
        )
        .group_by(Track.album_id)
        .having(func.count(Track.track_id).between(18, 20))
        .order_by(Track.album_id)
    )
    albums_with_three_long_tracks = (
        select(
            Track.album_id,
            func.count().label("long_track_count"),
        )
        .where(Track.milliseconds >= 180_000)
        .group_by(Track.album_id)
        .having(func.count() >= 3)
        .order_by(func.count().desc(), Track.album_id)
    )
    countries_with_ten_invoices = (
        select(
            Invoice.billing_country,
            func.count().label("invoice_count"),
        )
        .group_by(Invoice.billing_country)
        .having(func.count() >= 10)
        .order_by(func.count().desc(), Invoice.billing_country)
    )
    implicit_group_kept = (
        select(func.count().label("track_count"))
        .select_from(Track)
        .having(func.count() > 3_000)
    )
    implicit_group_rejected = (
        select(func.count().label("track_count"))
        .select_from(Track)
        .having(func.count() > 4_000)
    )
    sample = union_all(
        select(literal(1).label("group_id"), literal(None).label("value")),
        select(literal(1), literal(None)),
        select(literal(2), literal(5)),
    ).cte("sample")
    groups_with_positive_sum = (
        select(sample.c.group_id, func.sum(sample.c.value).label("total"))
        .group_by(sample.c.group_id)
        .having(func.sum(sample.c.value) > 0)
        .order_by(sample.c.group_id)
    )

    with SessionLocal() as session:
        print("Albums with 18 to 20 tracks, inclusive:")
        for row in session.execute(albums_with_18_to_20_tracks):
            print(row)

        print("Albums with at least three tracks of three minutes or longer:")
        for row in session.execute(albums_with_three_long_tracks):
            print(row)

        print("Countries with at least ten invoices:")
        for country_row in session.execute(countries_with_ten_invoices):
            print(country_row)

        print("HAVING keeps the implicit aggregate group:")
        print(session.execute(implicit_group_kept).all())
        print("HAVING can also discard the implicit aggregate group:")
        print(session.execute(implicit_group_rejected).all())

        print("A group whose SUM is NULL does not pass SUM(value) > 0:")
        for row in session.execute(groups_with_positive_sum):
            print(row)


if __name__ == "__main__":
    main()
