from sqlalchemy import Float, Integer, literal_column, select
from sqlalchemy.engine import Row
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album


def main() -> None:
    with SessionLocal() as session:
        expressions: Row[tuple[int, int, float]] = session.execute(
            select(
                literal_column("7 + 7", type_=Integer).label("sum"),
                literal_column("5 / 2", type_=Integer).label("integer_division"),
                literal_column("5.0 / 2", type_=Float).label("real_division"),
            )
        ).one()
        print(expressions)

        statement = select(Album).order_by(Album.album_id).limit(5)
        for album in session.scalars(statement):
            print(album.album_id, album.title, album.artist_id)


if __name__ == "__main__":
    main()
