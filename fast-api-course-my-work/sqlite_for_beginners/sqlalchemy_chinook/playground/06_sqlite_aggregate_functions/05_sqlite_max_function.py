from sqlalchemy import func, literal, select, union_all
from sqlalchemy.sql import Select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Track


def main() -> None:
    longest_duration = select(
        func.max(Track.milliseconds).label("maximum_milliseconds"),
        (func.max(Track.milliseconds) / 60_000.0).label("maximum_minutes"),
    )
    maximum_duration = select(func.max(Track.milliseconds))
    tracks_with_global_maximum = (
        select(Track.track_id, Track.name, Track.album_id, Track.milliseconds)
        .where(Track.milliseconds == maximum_duration.scalar_subquery())
        .order_by(Track.track_id)
    )
    maximum_by_album = (
        select(
            Track.album_id,
            func.max(Track.milliseconds).label("maximum_milliseconds"),
        )
        .where(Track.album_id.is_not(None))
        .group_by(Track.album_id)
        .subquery("maximum_by_album")
    )
    tracks_with_album_maximum = (
        select(
            Track.album_id,
            Album.title,
            Track.track_id,
            Track.name,
            Track.milliseconds,
        )
        .join(
            maximum_by_album,
            (maximum_by_album.c.album_id == Track.album_id)
            & (maximum_by_album.c.maximum_milliseconds == Track.milliseconds),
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
        func.max(values.c.value).label("maximum"),
        func.typeof(func.max(values.c.value)).label("result_type"),
    )
    scalar_maximum: Select[tuple[int, int | None]] = select(
        func.max(10, 20, 5).label("scalar_maximum"),
        func.max(10, None, 5).label("scalar_maximum_with_null"),
    )

    with SessionLocal() as session:
        print("Global maximum duration in milliseconds and minutes:")
        print(session.execute(longest_duration).one())

        print("All tracks with the global maximum:")
        for row in session.execute(tracks_with_global_maximum):
            print(row)

        print("First ten tracks tied for their album's maximum:")
        for album_maximum_row in session.execute(tracks_with_album_maximum.limit(10)):
            print(album_maximum_row)

        print("MAX with mixed SQLite storage classes:")
        print(session.execute(mixed_storage_classes).one())

        print("Scalar max() across arguments, including a NULL argument:")
        print(session.execute(scalar_maximum).one())


if __name__ == "__main__":
    main()
