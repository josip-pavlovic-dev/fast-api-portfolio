from sqlalchemy import select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, Track


def main() -> None:
    album_statement = (
        select(Album.album_id, Album.title)
        .order_by(Album.title.asc(), Album.album_id.asc())
        .limit(10)
    )
    composers_first_statement = (
        select(Track.track_id, Track.composer)
        .order_by(Track.composer.asc().nulls_first(), Track.track_id.asc())
        .limit(10)
    )
    composers_last_statement = (
        select(Track.track_id, Track.composer)
        .order_by(Track.composer.asc().nulls_last(), Track.track_id.asc())
        .limit(10)
    )

    with SessionLocal() as session:
        print(session.execute(album_statement).all())
        print("NULLS FIRST:", session.execute(composers_first_statement).all())
        print("NULLS LAST:", session.execute(composers_last_statement).all())


if __name__ == "__main__":
    main()
