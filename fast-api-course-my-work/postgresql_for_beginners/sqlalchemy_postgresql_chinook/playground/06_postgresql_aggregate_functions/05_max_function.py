from sqlalchemy import func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice, Track


def main() -> None:
    global_maximum_query = select(func.max(Track.milliseconds))
    global_maximum = global_maximum_query.scalar_subquery()
    tracks_with_global_maximum = (
        select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
        .where(Track.milliseconds == global_maximum)
        .order_by(Track.track_id)
    )
    album_maxima = (
        select(
            Track.album_id.label("album_id"),
            func.max(Track.milliseconds).label("longest_milliseconds"),
        )
        .where(Track.album_id.is_not(None))
        .group_by(Track.album_id)
        .subquery("album_maxima")
    )
    tracks_with_album_maximum = (
        select(Track.album_id, Track.track_id, Track.name, Track.milliseconds)
        .join(
            album_maxima,
            (album_maxima.c.album_id == Track.album_id)
            & (album_maxima.c.longest_milliseconds == Track.milliseconds),
        )
        .where(Track.album_id.is_not(None))
        .order_by(Track.album_id, Track.track_id)
    )
    invoice_maxima = select(
        func.max(Invoice.total).label("largest_invoice"),
        func.max(Invoice.total)
        .filter(Invoice.billing_country == "USA")
        .label("largest_us_invoice"),
    )

    with SessionLocal() as session:
        print("Global maximum duration in milliseconds:")
        print(session.execute(global_maximum_query).scalar_one())

        print("\nAll tracks with the global maximum:")
        for global_track_row in session.execute(tracks_with_global_maximum):
            print(global_track_row)

        print("\nFirst ten tracks tied for their album's maximum:")
        for album_track_row in session.execute(tracks_with_album_maximum.limit(10)):
            print(album_track_row)

        print("\nLargest invoice totals:")
        print(session.execute(invoice_maxima).one())


if __name__ == "__main__":
    main()
