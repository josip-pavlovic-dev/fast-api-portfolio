from sqlalchemy import false, func, literal, select, union_all
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track


def main() -> None:
    album_ten_tracks = (
        select(
            func.count().label("track_count"),
            func.group_concat(Track.name).label("default_separator"),
            func.group_concat(Track.name, ", ").label("custom_separator"),
        )
        .where(Track.album_id == 10)
    )
    tracks_by_album = (
        select(
            Track.album_id,
            func.count().label("track_count"),
            func.group_concat(Track.name, " | ").label("track_names"),
        )
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(10)
    )
    sample = union_all(
        select(literal("a").label("value")),
        select(literal("")),
        select(literal(None)),
        select(literal("b")),
    ).cte("sample")
    null_and_empty_strings = select(
        func.count().label("input_rows"),
        func.count(sample.c.value).label("non_null_values"),
        func.group_concat(sample.c.value, "|").label("concatenated"),
    )
    duplicates = union_all(
        select(literal("rock").label("value")),
        select(literal("jazz")),
        select(literal("rock")),
    ).cte("duplicates")
    unique_values = select(duplicates.c.value).distinct().subquery("unique_values")
    distinct_with_custom_separator = select(
        func.group_concat(unique_values.c.value, " | ")
    )
    empty = select(literal("x").label("value")).where(false()).cte("empty")
    empty_aggregate = select(
        func.count().label("input_rows"),
        func.group_concat(empty.c.value).label("concatenated"),
    )

    with SessionLocal() as session:
        print("Album 10 names (GROUP_CONCAT does not guarantee element order):")
        print(session.execute(album_ten_tracks).one())

        print("First ten album groups with concatenated track names:")
        for row in session.execute(tracks_by_album):
            print(row)

        print("NULL is skipped, while an empty string is retained:")
        print(session.execute(null_and_empty_strings).one())

        print("Distinct values with a custom separator via a subquery:")
        print(session.execute(distinct_with_custom_separator).one())

        print("GROUP_CONCAT over an empty input:")
        print(session.execute(empty_aggregate).one())


if __name__ == "__main__":
    main()
