from sqlalchemy import func, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Track


def main() -> None:
    tracks_with_albums = (
        select(Track.track_id, Track.name, Album.album_id, Album.title)
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
        .order_by(Track.track_id)
        .limit(5)
    )
    joined_counts = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Track.track_id)).label("tracks"),
            func.count(func.distinct(Album.album_id)).label("albums"),
        )
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
    )
    greatest_hits = (
        select(Album.album_id, Album.title, func.count().label("track_count"))
        .select_from(Album)
        .join(Track, Track.album_id == Album.album_id)
        .where(Album.title == "Greatest Hits")
        .group_by(Album.album_id, Album.title)
        .order_by(Album.album_id)
    )
    inner_join_count = (
        select(func.count())
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
    )
    left_join_count = (
        select(func.count())
        .select_from(Track)
        .outerjoin(Album, Album.album_id == Track.album_id)
    )

    with SessionLocal() as session:
        print("First five tracks with their albums:")
        for track_row in session.execute(tracks_with_albums):
            print(track_row)

        print("Joined rows, distinct tracks, distinct albums:")
        print(session.execute(joined_counts).one())

        print("Greatest Hits album(s) and track counts:")
        for album_row in session.execute(greatest_hits):
            print(album_row)

        print("INNER JOIN rows:", session.scalar(inner_join_count))
        print("LEFT JOIN rows:", session.scalar(left_join_count))


if __name__ == "__main__":
    main()
