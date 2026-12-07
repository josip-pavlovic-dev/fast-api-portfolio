from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track


def main() -> None:
    statement = (
        select(Track.track_id, Track.name)
        .where(Track.album_id.is_(None))
        .order_by(Track.track_id)
        .limit(10)
    )
    with SessionLocal() as session:
        print(session.execute(statement).all())


if __name__ == "__main__":
    main()
