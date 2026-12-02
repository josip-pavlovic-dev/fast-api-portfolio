from sqlalchemy import Float, Integer, literal_column, select
from sqlalchemy.engine import Row
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, Track


def main() -> None:
    print("Starting main function...\n")
    with SessionLocal() as session:

        # Prikaz rezultata izraza (ekspresija) u SQL-u
        expressions: Row[tuple[int, int, float]] = session.execute(
            select(
                literal_column("7 + 7", type_=Integer).label("zbir"),
                literal_column("5/2", type_=Integer).label("celobrojno_deljenje"),
                literal_column("5.0/2", type_=Float).label("decimalno_deljenje"),
            )
        ).one()

        # Prikaz rezultata izraza u tuple formatu
        print(f"Expressions (izrazi) u tuple formatu: {expressions}", "\n")

        # Prikaz rezultata izraza koristeći alijasa (alias) za kolone u SQL izrazu
        print(f"Expressions (izrazi) sa alijasima (Aliases): zbir={expressions.zbir}, celobrojno_deljenje={expressions.celobrojno_deljenje}, decimalno_deljenje={expressions.decimalno_deljenje}\n")

        # Prikaz prvih 5 albuma sa njihovim ID-jevima, naslovima i ID-jevima umetnika
        stmt = select(Album).order_by(Album.album_id).limit(5)

        for album in session.scalars(stmt):
            print(
                f"Album ID: {album.album_id}, Title: {album.title}, Artist ID: {album.artist_id}"
            )
        print("Finished printing albums.\n")

        # Prikaz prvih 5 pesama sa njihovim kompozitorima
        statement = (
                select(Track.name, Track.composer).order_by(Track.track_id).limit(5)
            )

        for name, composer in session.execute(statement):
            print(f"Track: {name}, Composer: {composer}")
        print("Finished printing tracks.\n")


if __name__ == "__main__":
    main()
