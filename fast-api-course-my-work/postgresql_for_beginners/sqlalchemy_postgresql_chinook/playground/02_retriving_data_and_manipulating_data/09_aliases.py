from sqlalchemy import select
from sqlalchemy.orm import aliased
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
    album_alias = aliased(Album, name="a")
    table_alias_statement = (
        select(album_alias.album_id, album_alias.title)
        .order_by(album_alias.album_id)
        .limit(5)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row.id, row.album_title)
        print(
            "Table alias:",
            session.execute(table_alias_statement).all(),
        )


if __name__ == "__main__":
    main()
