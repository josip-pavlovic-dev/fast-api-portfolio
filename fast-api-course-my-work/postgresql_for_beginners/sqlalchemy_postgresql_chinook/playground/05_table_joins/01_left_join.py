from sqlalchemy import and_, case, func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Artist


def main() -> None:
    joined_artists = (
        select(Artist.artist_id, Artist.name, Album.album_id, Album.title)
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .order_by(Artist.artist_id, Album.album_id)
    )
    summary = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Artist.artist_id)).label("distinct_artists"),
            func.count(Album.album_id).label("matched_albums"),
            func.sum(case((Album.album_id.is_(None), 1), else_=0)).label(
                "artists_without_albums"
            ),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
    )
    unmatched_artists = (
        select(Artist.artist_id, Artist.name)
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .where(Album.album_id.is_(None))
        .order_by(Artist.artist_id)
        .limit(10)
    )
    filter_in_on = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Artist.artist_id)).label("distinct_artists"),
            func.count(Album.album_id).label("matched_a_albums"),
            func.sum(case((Album.album_id.is_(None), 1), else_=0)).label(
                "null_extended_rows"
            ),
        )
        .select_from(Artist)
        .outerjoin(
            Album,
            and_(
                Album.artist_id == Artist.artist_id,
                Album.title.like("A%"),
            ),
        )
    )
    filter_in_where = (
        select(
            func.count().label("matching_album_rows"),
            func.count(func.distinct(Artist.artist_id)).label(
                "artists_with_matching_album"
            ),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .where(Album.title.like("A%"))
    )

    with SessionLocal() as session:
        print("Prvih 10 redova LEFT JOIN-a:")
        for joined_row in session.execute(joined_artists.limit(10)):
            print(joined_row)

        print("\nBroj redova, izvođača i albuma:")
        print(session.execute(summary).one())

        print("\nPrvih 10 izvođača bez albuma:")
        for unmatched_artist in session.execute(unmatched_artists):
            print(unmatched_artist)

        print("\nFilter naslova u ON:")
        print(session.execute(filter_in_on).one())

        print("\nIsti filter u WHERE:")
        print(session.execute(filter_in_where).one())


if __name__ == "__main__":
    main()
