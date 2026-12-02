from sqlalchemy import func, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track


def main() -> None:
    second_page = (
        select(Track.track_id, Track.name).order_by(Track.track_id).limit(5).offset(5)
    )
    album_tracks = (
        select(Track.track_id, Track.name)
        .where(Track.album_id == 1)
        .order_by(Track.track_id)
        .limit(4)
    )
    album_track_count = (
        select(func.count()).select_from(Track).where(Track.album_id == 1)
    )

    with SessionLocal() as session:
        print("Druga stranica od po pet numera:")
        for page_row in session.execute(second_page):
            print(page_row)

        print("Album 1, najviše četiri numere:")
        for album_row in session.execute(album_tracks):
            print(album_row)
        print("Ukupno numera na albumu 1:", session.scalar(album_track_count))


if __name__ == "__main__":
    main()
