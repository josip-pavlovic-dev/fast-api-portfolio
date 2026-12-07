from sqlalchemy import Boolean, Integer, Numeric, literal_column, select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album


def main() -> None:
    with SessionLocal() as session:
        expressions = session.execute(
            select(
                literal_column("7 + 7", type_=Integer).label("sum"),
                literal_column("5 / 2", type_=Integer).label("integer_division"),
                literal_column("5.0 / 2", type_=Numeric).label("numeric_division"),
                literal_column("5 > 2", type_=Boolean).label("is_greater"),
            )
        ).one()
        print(expressions)

        statement = select(Album.title).order_by(Album.album_id).limit(3)
        print(session.scalars(statement).all())


if __name__ == "__main__":
    main()
