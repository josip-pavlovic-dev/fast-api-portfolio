from sqlalchemy import false, func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Invoice, Track


def main() -> None:
    invoice_total = select(
        func.count().label("invoice_count"),
        func.sum(Invoice.total).label("invoice_total"),
    )
    track_duration_by_album = (
        select(
            Track.album_id,
            func.count().label("track_count"),
            func.sum(Track.milliseconds).label("total_milliseconds"),
            func.round(
                func.sum(Track.milliseconds) / 60_000.0,
                2,
            ).label("total_minutes"),
        )
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(10)
    )
    values = union_all(
        select(literal(1).label("value")),
        select(literal(1)),
        select(literal(None)),
    ).cte("values")
    distinct_sums = select(
        func.sum(values.c.value).label("sum_all"),
        func.sum(values.c.value.distinct()).label("sum_distinct"),
    )
    empty = select(literal(1).label("value")).where(false()).cte("empty")
    empty_sums = select(
        func.sum(empty.c.value).label("sum_value"),
        func.total(empty.c.value).label("total_value"),
    )
    real_values = union_all(
        select(literal(0.1).label("value")),
        select(literal(0.2)),
    ).cte("real_values")
    approximate_sum = select(
        func.sum(real_values.c.value).label("sum_value"),
        func.typeof(func.sum(real_values.c.value)).label("storage_type"),
    )

    with SessionLocal() as session:
        print("Invoice count and sum:")
        print(session.execute(invoice_total).one())

        print("Total duration for the first ten album groups:")
        for row in session.execute(track_duration_by_album):
            print(row)

        print("SUM over all versus distinct values:")
        print(session.execute(distinct_sums).one())

        print("SUM and SQLite TOTAL over an empty input:")
        print(session.execute(empty_sums).one())

        print("Floating-point sum and SQLite storage class:")
        print(session.execute(approximate_sum).one())


if __name__ == "__main__":
    main()
