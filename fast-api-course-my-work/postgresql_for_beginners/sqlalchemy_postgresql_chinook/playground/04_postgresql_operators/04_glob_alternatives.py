from sqlalchemy import select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Track


def main() -> None:
    similar_statement = (
        select(Track.track_id, Track.name)
        .where(Track.name.bool_op("SIMILAR TO")("[Mm]an%"))
        .order_by(Track.name, Track.track_id)
        .limit(10)
    )
    case_sensitive_regex = (
        select(Track.track_id, Track.name)
        .where(Track.name.regexp_match(r"^[Mm]an.*$"))
        .order_by(Track.name, Track.track_id)
        .limit(10)
    )
    case_insensitive_regex = (
        select(Track.track_id, Track.name)
        .where(Track.name.regexp_match(r"^man.*$", flags="i"))
        .order_by(Track.name, Track.track_id)
        .limit(10)
    )

    with SessionLocal() as session:
        print("SIMILAR TO:", session.execute(similar_statement).all())
        print("POSIX regex:", session.execute(case_sensitive_regex).all())
        print("POSIX regex bez razlike u veličini slova:")
        print(session.execute(case_insensitive_regex).all())


if __name__ == "__main__":
    main()
