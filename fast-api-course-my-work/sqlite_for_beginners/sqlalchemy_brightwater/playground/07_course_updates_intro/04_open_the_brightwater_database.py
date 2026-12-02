from sqlalchemy import select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Store
from sqlalchemy_brightwater.models import Category


def main() -> None:
    with SessionLocal() as session:
        statement = select(Store.store_name, Store.city, Store.state).order_by(
            Store.store_id
        )
        for store_name, city, state in session.execute(statement):
            print(store_name, city, state)

    with SessionLocal() as session:
        category = session.scalars(
            select(Category).where(Category.category_name == "Cookware")
        ).one()
        print(
            category.category_name,
            category.parent.category_name if category.parent else None,
        )


if __name__ == "__main__":
    main()
