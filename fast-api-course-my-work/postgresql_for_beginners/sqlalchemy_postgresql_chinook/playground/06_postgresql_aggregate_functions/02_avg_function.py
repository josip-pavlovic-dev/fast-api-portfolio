from sqlalchemy import Numeric, cast, func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice, Track


def main() -> None:
    average_duration = select(
        func.count(Track.milliseconds).label("durations_counted"),
        func.avg(Track.milliseconds).label("average_milliseconds"),
        (func.avg(Track.milliseconds) / cast(60_000, Numeric)).label("average_minutes"),
    ).select_from(Track)
    average_by_album = (
        select(
            Track.album_id,
            func.count(Track.milliseconds).label("durations_counted"),
            func.avg(Track.milliseconds).label("average_milliseconds"),
            func.round(
                func.avg(Track.milliseconds) / cast(60_000, Numeric),
                2,
            ).label("average_minutes"),
        )
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(10)
    )
    album_one_division = select(
        func.round(
            func.avg(Track.milliseconds) / cast(60_000, Numeric),
            2,
        ).label("average_after_averaging"),
        func.round(
            func.avg(Track.milliseconds.op("/")(60_000)),
            2,
        ).label("average_after_integer_division"),
    ).where(Track.album_id == 1)
    invoice_averages = select(
        func.avg(Invoice.total).label("average_invoice"),
        func.avg(Invoice.total.distinct()).label("average_distinct_amount"),
        func.avg(Invoice.total)
        .filter(Invoice.billing_country == "USA")
        .label("average_usa_invoice"),
    ).select_from(Invoice)

    with SessionLocal() as session:
        print("Prosek trajanja svih numera:")
        print(session.execute(average_duration).one())

        print("\nProsek trajanja numera po albumu (prvih 10 albuma):")
        for album_row in session.execute(average_by_album):
            print(album_row)

        print("\nDeljenje nakon AVG() naspram celobrojnog deljenja po redu:")
        print(session.execute(album_one_division).one())

        print("\nProsek svih iznosa, različitih iznosa i USA računa:")
        print(session.execute(invoice_averages).one())


if __name__ == "__main__":
    main()
