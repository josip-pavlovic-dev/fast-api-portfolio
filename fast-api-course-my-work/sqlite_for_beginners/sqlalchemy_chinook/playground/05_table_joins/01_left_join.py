from sqlalchemy import case, func, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Artist


def main() -> None:
    joined_counts = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Artist.artist_id)).label("artists"),
            func.count(func.distinct(Album.album_id)).label("albums"),
            func.sum(case((Album.album_id.is_(None), 1), else_=0)).label(
                "artists_without_album"
            ),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
    )
    artists_without_albums = (
        select(Artist.artist_id, Artist.name)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .where(Album.album_id.is_(None))
        .order_by(Artist.artist_id)
    )
    albums_starting_with_a_in_on = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Artist.artist_id)).label("artists"),
            func.sum(case((Album.album_id.is_(None), 1), else_=0)).label(
                "null_extended_rows"
            ),
        )
        .select_from(Artist)
        .outerjoin(
            Album,
            (Album.artist_id == Artist.artist_id) & Album.title.like("A%"),
        )
    )
    albums_starting_with_a_in_where = (
        select(
            func.count().label("joined_rows"),
            func.count(func.distinct(Artist.artist_id)).label("artists"),
        )
        .select_from(Artist)
        .outerjoin(Album, Album.artist_id == Artist.artist_id)
        .where(Album.title.like("A%"))
    )

    with SessionLocal() as session:
        print("LEFT JOIN: joined rows, artists, albums, artists without albums")
        print(session.execute(joined_counts).one())

        print("First ten artists without albums:")
        for artist_row in session.execute(artists_without_albums).fetchmany(10):
            print(artist_row)

        print("Filter in ON: rows, artists, NULL-extended rows")
        print(session.execute(albums_starting_with_a_in_on).one())

        print("Same filter in WHERE: rows, artists")
        print(session.execute(albums_starting_with_a_in_where).one())


if __name__ == "__main__":
    main()
