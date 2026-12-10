from sqlalchemy import select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track


def main() -> None:
    case_sensitive_prefix = (
        select(Track.track_id, Track.name)
        .where(Track.name.like("Wild%"))
        .order_by(Track.name, Track.track_id)
    )
    case_sensitive_lowercase_prefix = (
        select(Track.track_id, Track.name)
        .where(Track.name.like("wild%"))
        .order_by(Track.name, Track.track_id)
    )
    case_insensitive_prefix = (
        select(Track.track_id, Track.name)
        .where(Track.name.ilike("wild%"))
        .order_by(Track.name, Track.track_id)
    )
    substring = (
        select(Track.track_id, Track.name)
        .where(Track.name.ilike("%wild%"))
        .order_by(Track.name, Track.track_id)
        .limit(10)
    )

    with SessionLocal() as session:
        print("LIKE 'Wild%':", session.execute(case_sensitive_prefix).all())
        print(
            "LIKE 'wild%':",
            session.execute(case_sensitive_lowercase_prefix).all(),
        )
        print("ILIKE 'wild%':", session.execute(case_insensitive_prefix).all())
        print("ILIKE '%wild%':", session.execute(substring).all())


if __name__ == "__main__":
    main()
