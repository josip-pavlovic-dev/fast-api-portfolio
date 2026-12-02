from sqlalchemy import func, literal, select, union_all
from sqlalchemy.sql import Select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Track


def main() -> None:
    shortest_duration = select(
        func.min(Track.milliseconds).label("minimum_milliseconds"),
        (func.min(Track.milliseconds) / 60_000.0).label("minimum_minutes"),
    )
    minimum_duration = select(func.min(Track.milliseconds))
    tracks_with_global_minimum = (
        select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
        .where(Track.milliseconds == minimum_duration.scalar_subquery())
        .order_by(Track.track_id)
    )
    minimum_by_album = (
        select(
            Track.album_id,
            func.min(Track.milliseconds).label("minimum_milliseconds"),
        )
        .where(Track.album_id.is_not(None))
        .group_by(Track.album_id)
        .subquery("minimum_by_album")
    )
    tracks_with_album_minimum = (
        select(
            Track.album_id,
            Album.title,
            Track.track_id,
            Track.name,
            Track.milliseconds,
        )
        .join(
            minimum_by_album,
            (minimum_by_album.c.album_id == Track.album_id)
            & (minimum_by_album.c.minimum_milliseconds == Track.milliseconds),
        )
        .join(Album, Album.album_id == Track.album_id)
        .order_by(Track.album_id, Track.track_id)
    )
    values = union_all(
        select(literal(100).label("value")),
        select(literal("9")),
        select(literal("10")),
        select(literal(None)),
    ).cte("values")
    mixed_storage_classes = select(
        func.min(values.c.value).label("minimum"),
        func.typeof(func.min(values.c.value)).label("result_type"),
    )
    scalar_minimum: Select[tuple[int, int | None]] = select(
        func.min(10, 20, 5).label("scalar_minimum"),
        func.min(10, None, 5).label("scalar_minimum_with_null"),
    )

    with SessionLocal() as session:
        print("Global minimum duration in milliseconds and minutes:")
        print(session.execute(shortest_duration).one())

        print("All tracks with the global minimum:")
        for row in session.execute(tracks_with_global_minimum):
            print(row)

        print("First ten tracks tied for their album's minimum:")
        for album_minimum_row in session.execute(tracks_with_album_minimum.limit(10)):
            print(album_minimum_row)

        print("MIN with mixed SQLite storage classes:")
        print(session.execute(mixed_storage_classes).one())

        print("Scalar min() across arguments, including a NULL argument:")
        print(session.execute(scalar_minimum).one())


if __name__ == "__main__":
    main()
