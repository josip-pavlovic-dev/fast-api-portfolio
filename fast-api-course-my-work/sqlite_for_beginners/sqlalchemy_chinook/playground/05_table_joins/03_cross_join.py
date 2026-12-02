from sqlalchemy import false, func, select, true
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Album, MediaType


def main() -> None:
    album_media_pairs = (
        select(
            Album.album_id,
            Album.title,
            MediaType.media_type_id,
            MediaType.name,
        )
        .select_from(Album)
        .join(MediaType, true())
        .order_by(Album.album_id, MediaType.media_type_id)
        .limit(10)
    )
    counts = select(
        select(func.count()).select_from(Album).scalar_subquery(),
        select(func.count()).select_from(MediaType).scalar_subquery(),
        select(func.count()).select_from(Album).join(MediaType, true()).scalar_subquery(),
    )
    empty_media_types = (
        select(MediaType.media_type_id)
        .where(false())
        .cte("empty_media_types")
    )
    empty_product_count = (
        select(func.count())
        .select_from(Album)
        .join(empty_media_types, true())
    )

    with SessionLocal() as session:
        print("First ten album/type combinations:")
        for pair_row in session.execute(album_media_pairs):
            print(pair_row)

        print("Album count, media type count, Cartesian product count:")
        print(session.execute(counts).one())

        print("Product count with an empty right side:")
        print(session.scalar(empty_product_count))


if __name__ == "__main__":
    main()
