from sqlalchemy import Numeric, cast, func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice, Track


def main() -> None:
    shortest_duration = select(
        func.min(Track.milliseconds).label("shortest_milliseconds"),
        (func.min(Track.milliseconds) / cast(60_000, Numeric)).label(
            "shortest_minutes"
        ),
    )
    global_minimum_query = select(func.min(Track.milliseconds))
    global_minimum = global_minimum_query.scalar_subquery()
    tracks_with_global_minimum = (
        select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
        .where(Track.milliseconds == global_minimum)
        .order_by(Track.track_id)
    )
    album_minima = (
        select(
            Track.album_id.label("album_id"),
            func.min(Track.milliseconds).label("shortest_milliseconds"),
        )
        .where(Track.album_id.is_not(None))
        .group_by(Track.album_id)
        .subquery("album_minima")
    )
    tracks_with_album_minimum = (
        select(Track.album_id, Track.track_id, Track.name, Track.milliseconds)
        .join(
            album_minima,
            (album_minima.c.album_id == Track.album_id)
            & (album_minima.c.shortest_milliseconds == Track.milliseconds),
        )
        .where(Track.album_id.is_not(None))
        .order_by(Track.album_id, Track.track_id)
    )
    invoice_minima = select(
        func.min(Invoice.total).label("smallest_invoice"),
        func.min(Invoice.total)
        .filter(Invoice.billing_country == "USA")
        .label("smallest_us_invoice"),
        func.min(Invoice.invoice_date).label("earliest_invoice"),
    )

    with SessionLocal() as session:
        print("Global minimum duration in milliseconds and minutes:")
        print(session.execute(shortest_duration).one())

        print("\nAll tracks with the global minimum:")
        for global_track_row in session.execute(tracks_with_global_minimum):
            print(global_track_row)

        print("\nFirst ten tracks tied for their album's minimum:")
        for album_track_row in session.execute(tracks_with_album_minimum.limit(10)):
            print(album_track_row)

        print("\nInvoice minima:")
        print(session.execute(invoice_minima).one())


if __name__ == "__main__":
    main()
