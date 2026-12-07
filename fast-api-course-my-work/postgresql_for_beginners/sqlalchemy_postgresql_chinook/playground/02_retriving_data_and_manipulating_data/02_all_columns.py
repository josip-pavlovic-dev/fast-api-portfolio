from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album


def main() -> None:
    statement = select(Album).order_by(Album.album_id).limit(5)
    with SessionLocal() as session:
        for album in session.scalars(statement):
            print(album.album_id, album.title, album.artist_id)


if __name__ == "__main__":
    main()
