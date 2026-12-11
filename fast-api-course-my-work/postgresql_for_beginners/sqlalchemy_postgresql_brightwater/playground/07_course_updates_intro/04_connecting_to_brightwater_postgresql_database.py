from sqlalchemy import select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Category, Store


def main() -> None:
    with SessionLocal() as session:
        stores = select(
            Store.store_id, Store.store_name, Store.city, Store.state
        ).order_by(Store.store_id)
        for store in session.execute(stores):
            print(store)

        category = session.scalars(
            select(Category).where(Category.category_name == "Cookware")
        ).one()
        parent_name = category.parent.category_name if category.parent else None
        print("Kategorija i roditelj:", category.category_name, parent_name)


if __name__ == "__main__":
    main()
