from sqlalchemy import literal, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track


def main() -> None:
    tracks_by_prefix = (
        select(Track.track_id, Track.name)
        .where(Track.name.bool_op("GLOB")("Man*"))
        .order_by(Track.name, Track.track_id)
    )
    edge_cases = select(
        literal("track1").bool_op("GLOB")("track?"),
        literal("track1").bool_op("GLOB")("track_"),
        literal("Man").bool_op("GLOB")("man*"),
    )

    with SessionLocal() as session:
        print("Nazivi koji počinju sa Man:")
        for track_row in session.execute(tracks_by_prefix):
            print(track_row)

        print("Jedan znak ?, doslovna _, mala i velika slova:")
        print(session.execute(edge_cases).one())


if __name__ == "__main__":
    main()
