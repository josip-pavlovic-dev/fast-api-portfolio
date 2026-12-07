from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album


def main() -> None:
    album_id = Album.album_id.label("id")
    album_title = Album.title.label("album_title")
    statement = (
        select(album_id, album_title)
        .order_by(album_title, Album.album_id)
        .limit(5)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row.id, row.album_title)


if __name__ == "__main__":
    main()
