from sqlalchemy import func, select, true
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, MediaType


def main() -> None:
    cartesian_product = (
        select(
            Album.album_id,
            Album.title,
            MediaType.media_type_id,
            MediaType.name,
        )
        .select_from(Album)
        .join(MediaType, true())
        .order_by(Album.album_id, MediaType.media_type_id)
    )
    album_count = select(func.count()).select_from(Album)
    media_type_count = select(func.count()).select_from(MediaType)
    combination_count = select(func.count()).select_from(Album).join(MediaType, true())

    with SessionLocal() as session:
        print("Prvih deset kombinacija album–tip medija:")
        for combination_row in session.execute(cartesian_product.limit(10)):
            print(combination_row)

        print("\nBroj redova ulaznih tabela i proizvoda:")
        print(
            session.execute(album_count).scalar_one(),
            session.execute(media_type_count).scalar_one(),
            session.execute(combination_count).scalar_one(),
        )


if __name__ == "__main__":
    main()
