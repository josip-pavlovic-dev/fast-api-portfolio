from sqlalchemy import and_, func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Track


def main() -> None:
    joined_tracks = (
        select(Track.track_id, Track.name, Album.album_id, Album.title)
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
        .order_by(Track.track_id)
    )
    summary = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Track.track_id)).label("distinct_tracks"),
            func.count(func.distinct(Album.album_id)).label("albums_in_result"),
        )
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
    )
    albums_by_track_count = (
        select(
            Album.album_id,
            Album.title,
            func.count(Track.track_id).label("track_count"),
        )
        .select_from(Album)
        .join(Track, Track.album_id == Album.album_id)
        .group_by(Album.album_id, Album.title)
        .order_by(func.count(Track.track_id).desc(), Album.album_id)
        .limit(5)
    )
    filter_in_on = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Track.track_id)).label("distinct_tracks"),
        )
        .select_from(Track)
        .join(
            Album,
            and_(
                Album.album_id == Track.album_id,
                Album.title.like("A%"),
            ),
        )
    )
    filter_in_where = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Track.track_id)).label("distinct_tracks"),
        )
        .select_from(Track)
        .join(Album, Album.album_id == Track.album_id)
        .where(Album.title.like("A%"))
    )
    tracks_without_album = (
        select(Track.track_id, Track.name)
        .select_from(Track)
        .outerjoin(Album, Album.album_id == Track.album_id)
        .where(Album.album_id.is_(None))
        .order_by(Track.track_id)
    )

    with SessionLocal() as session:
        print("Prvih pet numera sa albumom:")
        for track_album_row in session.execute(joined_tracks.limit(5)):
            print(track_album_row)

        print("\nBroj redova, numera i albuma:")
        print(session.execute(summary).one())

        print("\nPet albuma sa najviše numera:")
        for album_count_row in session.execute(albums_by_track_count):
            print(album_count_row)

        print("\nFilter naslova u ON:")
        print(session.execute(filter_in_on).one())

        print("\nIsti filter naslova u WHERE:")
        print(session.execute(filter_in_where).one())

        print("\nNumere bez albuma:")
        print(session.execute(tracks_without_album).all())


if __name__ == "__main__":
    main()
