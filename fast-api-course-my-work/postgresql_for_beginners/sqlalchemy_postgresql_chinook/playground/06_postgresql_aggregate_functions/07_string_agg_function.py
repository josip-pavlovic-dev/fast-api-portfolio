from sqlalchemy import String, cast, false, func, literal, select, union_all
from sqlalchemy.dialects.postgresql import aggregate_order_by
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track


def main() -> None:
    album_ten_tracks = (
        select(
            func.count().label("track_count"),
            func.string_agg(
                Track.name,
                aggregate_order_by(literal(", "), Track.track_id),
            ).label("track_names"),
        )
        .where(Track.album_id == 10)
    )
    tracks_by_album = (
        select(
            Track.album_id,
            func.count().label("track_count"),
            func.string_agg(
                Track.name,
                aggregate_order_by(literal(" | "), Track.name, Track.track_id),
            ).label("track_names"),
        )
        .where(Track.album_id.is_not(None))
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(5)
    )
    filtered_track_names = (
        select(
            func.string_agg(
                Track.name,
                aggregate_order_by(literal(", "), Track.track_id),
            )
            .filter(Track.name.like("S%"))
            .label("s_tracks")
        )
        .where(Track.album_id == 10)
    )
    distinct_track_names = select(
        func.string_agg(
            Track.name.distinct(),
            aggregate_order_by(literal(" | "), Track.name),
        ).label("unique_names")
    ).where(Track.album_id == 10)
    track_ids_as_text = select(
        func.string_agg(
            cast(Track.track_id, String),
            aggregate_order_by(literal(", "), Track.track_id),
        ).label("track_ids")
    ).where(Track.album_id == 10)

    sample = union_all(
        select(literal("a").label("value"), literal(1).label("position")),
        select(cast(literal(None), String), literal(2)),
        select(literal(""), literal(3)),
        select(literal("b"), literal(4)),
    ).cte("sample")
    null_and_empty_strings = select(
        func.count().label("input_rows"),
        func.count(sample.c.value).label("non_null_values"),
        func.string_agg(
            sample.c.value,
            aggregate_order_by(literal("|"), sample.c.position),
        ).label("concatenated"),
        func.string_agg(
            sample.c.value,
            aggregate_order_by(cast(literal(None), String), sample.c.position),
        ).label("no_separator"),
    )

    empty = (
        select(cast(literal("x"), String).label("value"))
        .where(false())
        .cte("empty")
    )
    empty_aggregate = select(
        func.count().label("input_rows"),
        func.string_agg(empty.c.value, literal("|")).label("concatenated"),
    ).select_from(empty)

    with SessionLocal() as session:
        print("Album 10 track names in track-id order:")
        print(session.execute(album_ten_tracks).one())

        print("\nFirst five albums with ordered track names:")
        for album_track_row in session.execute(tracks_by_album):
            print(album_track_row)

        print("\nTrack names starting with S on album 10:")
        print(session.execute(filtered_track_names).one())

        print("\nDistinct names with a custom separator:")
        print(session.execute(distinct_track_names).one())

        print("\nNumeric track identifiers cast to text:")
        print(session.execute(track_ids_as_text).one())

        print("\nNULL is skipped, empty text is retained, and a NULL delimiter adds no text:")
        print(session.execute(null_and_empty_strings).one())

        print("\nSTRING_AGG over an empty input:")
        print(session.execute(empty_aggregate).one())


if __name__ == "__main__":
    main()
