from sqlalchemy import Numeric, cast, false, func, literal, select, union_all
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Artist, Invoice, Track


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
    albums_with_long_track = (
        select(
            Track.album_id,
            func.count(Track.track_id).label("track_count"),
        )
        .group_by(Track.album_id)
        .having(func.max(Track.milliseconds) > 300_000)
        .order_by(func.max(Track.milliseconds).desc(), Track.album_id)
        .limit(5)
    )
    albums_with_three_long_tracks = (
        select(
            Track.album_id,
            func.count(Track.track_id).label("qualifying_track_count"),
        )
        .where(Track.milliseconds >= 180_000)
        .group_by(Track.album_id)
        .having(func.count(Track.track_id) >= 3)
        .order_by(func.count(Track.track_id).desc(), Track.album_id)
        .limit(5)
    )
    countries_with_large_totals = (
        select(
            Invoice.billing_country,
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("invoice_total"),
        )
        .group_by(Invoice.billing_country)
        .having(func.count() >= 20, func.sum(Invoice.total) > 150)
        .order_by(func.sum(Invoice.total).desc(), Invoice.billing_country)
    )
    countries_with_filtered_totals = (
        select(
            Invoice.billing_country,
            func.count().label("invoice_count"),
            func.count().filter(Invoice.total >= 10).label("invoices_at_least_10"),
            func.sum(Invoice.total)
            .filter(Invoice.total >= 10)
            .label("subtotal_at_least_10"),
        )
        .group_by(Invoice.billing_country)
        .having(func.count() >= 20)
        .order_by(func.count().desc(), Invoice.billing_country)
        .limit(5)
    )
    implicit_group_kept = (
        select(
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("total_amount"),
        )
        .select_from(Invoice)
        .having(func.count() >= 400)
    )
    implicit_group_rejected = (
        select(
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("total_amount"),
        )
        .select_from(Invoice)
        .having(func.count() >= 500)
    )
    empty_implicit_group = (
        select(func.count().label("input_rows"))
        .select_from(Invoice)
        .where(false())
        .having(func.count() == 0)
    )
    empty_grouped_input = (
        select(
            Invoice.billing_country,
            func.count().label("invoice_count"),
        )
        .where(false())
        .group_by(Invoice.billing_country)
        .having(func.count() == 0)
    )
    sample = union_all(
        select(
            literal(1).label("group_id"),
            cast(literal(None), Numeric).label("value"),
        ),
        select(literal(1), cast(literal(None), Numeric)),
        select(literal(2), cast(literal(5), Numeric)),
        select(literal(2), cast(literal(0), Numeric)),
    ).cte("sample")
    groups_with_positive_sum = (
        select(
            sample.c.group_id,
            func.count().label("row_count"),
            func.sum(sample.c.value).label("total"),
        )
        .group_by(sample.c.group_id)
        .having(func.sum(sample.c.value) > 0)
        .order_by(sample.c.group_id)
    )
    artists_without_albums = (
        select(
            Artist.artist_id,
            Artist.name,
            func.count().label("joined_rows"),
            func.count(Album.album_id).label("album_count"),
        )
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .group_by(Artist.artist_id, Artist.name)
        .having(func.count(Album.album_id) == 0)
        .order_by(Artist.artist_id)
        .limit(5)
    )

    with SessionLocal() as session:
        print("Albums with 18 to 20 tracks, inclusive:")
        for album_row in session.execute(albums_with_18_to_20_tracks):
            print(album_row)

        print("\nAlbums with a track longer than 300,000 milliseconds:")
        for long_track_album_row in session.execute(albums_with_long_track):
            print(long_track_album_row)

        print("\nAlbums with at least three tracks of three minutes or longer:")
        for qualifying_album_row in session.execute(albums_with_three_long_tracks):
            print(qualifying_album_row)

        print("\nCountries meeting both invoice-count and total conditions:")
        for country_total_row in session.execute(countries_with_large_totals):
            print(country_total_row)

        print("\nFILTER changes aggregate inputs; HAVING keeps country groups:")
        for filtered_country_row in session.execute(countries_with_filtered_totals):
            print(filtered_country_row)

        print("\nHAVING keeps the implicit aggregate group:")
        print(session.execute(implicit_group_kept).all())
        print("\nHAVING rejects the implicit aggregate group:")
        print(session.execute(implicit_group_rejected).all())

        print("\nEmpty implicit group with COUNT(*) = 0:")
        print(session.execute(empty_implicit_group).all())
        print("\nEmpty grouped input:")
        print(session.execute(empty_grouped_input).all())

        print("\nA NULL SUM does not pass SUM(value) > 0:")
        for positive_sum_group_row in session.execute(groups_with_positive_sum):
            print(positive_sum_group_row)

        print("\nFirst five artists without albums:")
        for artist_without_album_row in session.execute(artists_without_albums):
            print(artist_without_album_row)


if __name__ == "__main__":
    main()
