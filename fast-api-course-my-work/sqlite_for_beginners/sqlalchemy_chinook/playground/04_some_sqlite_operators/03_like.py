from sqlalchemy import literal, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track


def main() -> None:
    tracks_by_prefix = (
        select(Track.track_id, Track.name)
        .where(Track.name.like("Wild%"))
        .order_by(Track.name, Track.track_id)
    )
    edge_cases = select(
        literal("100%_").contains("%_", autoescape=True),
        literal("a").like("A"),
        literal("æ").like("Æ"),
    )

    with SessionLocal() as session:
        print("Nazivi koji počinju sa Wild:")
        for track_row in session.execute(tracks_by_prefix):
            print(track_row)

        print("Doslovni % i _, ASCII a/A, Unicode æ/Æ:")
        print(session.execute(edge_cases).one())


if __name__ == "__main__":
    main()
