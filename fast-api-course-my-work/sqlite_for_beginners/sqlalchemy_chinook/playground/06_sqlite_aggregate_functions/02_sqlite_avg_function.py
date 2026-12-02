from sqlalchemy import case, func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track


def main() -> None:
    overall_average = select(
        func.avg(Track.milliseconds).label("average_milliseconds"),
        func.avg(Track.milliseconds / 60_000.0).label("average_minutes"),
    )
    average_by_album = (
        select(
            Track.album_id,
            func.count().label("track_count"),
            func.avg(Track.milliseconds).label("average_milliseconds"),
            func.round(
                func.avg(Track.milliseconds) / 60_000.0,
                2,
            ).label("average_minutes"),
        )
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(10)
    )
    album_one_division = select(
        func.avg(Track.milliseconds / 60_000.0).label("real_division"),
        func.avg(Track.milliseconds.op("/")(60_000)).label("integer_division"),
    ).where(Track.album_id == 1)
    conditional_average = select(
        func.avg(
            case((Track.milliseconds >= 180_000, Track.milliseconds))
        ).label("qualifying_average"),
        func.avg(
            case((Track.milliseconds >= 180_000, Track.milliseconds), else_=0)
        ).label("average_with_zero_else"),
    )
    values = union_all(
        select(literal(60_000).label("value")),
        select(literal(60_000)),
        select(literal(120_000)),
        select(literal(None)),
    ).cte("values")
    distinct_averages = select(
        func.avg(values.c.value).label("average_all_values"),
        func.avg(values.c.value.distinct()).label("average_distinct_values"),
    )
    mixed_values = union_all(
        select(literal(10).label("value")),
        select(literal("not numeric")),
        select(literal(None)),
    ).cte("mixed_values")
    sqlite_text_average = select(
        func.count(mixed_values.c.value).label("non_null_values"),
        func.avg(mixed_values.c.value).label("average"),
    )

    with SessionLocal() as session:
        print("Overall average duration:")
        print(session.execute(overall_average).one())

        print("Average duration for the first ten album groups:")
        for row in session.execute(average_by_album):
            print(row)

        print("Album 1 average using real versus integer division:")
        print(session.execute(album_one_division).one())

        print("Conditional average: NULL ELSE versus zero ELSE:")
        print(session.execute(conditional_average).one())

        print("AVG(value) versus AVG(DISTINCT value):")
        print(session.execute(distinct_averages).one())

        print("SQLite average with numeric, nonnumeric text, and NULL:")
        print(session.execute(sqlite_text_average).one())


if __name__ == "__main__":
    main()
