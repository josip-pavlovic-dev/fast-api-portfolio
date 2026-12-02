from sqlalchemy import select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Artist, Track


def main() -> None:
    with SessionLocal() as session:
        tracks = (
            select(
                Track.track_id,
                Track.name,
                Track.composer,
                Track.unit_price,
            )
            .order_by(Track.track_id)
            .limit(5)
        )
        for row in session.execute(tracks):
            print(row)

        artists = (
            select(Artist.artist_id, Artist.name).order_by(Artist.artist_id).limit(5)
        )
        for artist_row in session.execute(artists):
            print(artist_row)


if __name__ == "__main__":
    main()
