from sqlalchemy import func, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Track


def main() -> None:
    statement = (
        select(
            Track.track_id,
            Track.unit_price,
            func.typeof(Track.unit_price).label("sqlite_storage_class"),
        )
        .order_by(Track.track_id)
        .limit(5)
    )

    print("SQLAlchemy mapped type:", Track.__table__.c.UnitPrice.type)
    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row)


if __name__ == "__main__":
    main()
