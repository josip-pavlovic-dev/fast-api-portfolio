from sqlalchemy import select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album


def main() -> None:
    with SessionLocal() as session:
        all_columns = select(Album).order_by(Album.album_id).limit(5)
        for album in session.scalars(all_columns):
            print(album.album_id, album.title, album.artist_id)

        selected_columns = (
            select(Album.album_id, Album.title).order_by(Album.album_id).limit(5)
        )
        for row in session.execute(selected_columns):
            print(row)


if __name__ == "__main__":
    main()
