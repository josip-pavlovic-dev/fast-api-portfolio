from sqlalchemy import and_, func, select, true
from sqlalchemy.orm import aliased
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
    Category,
    Employee,
    Order,
    Store,
)


def main() -> None:
    manager = aliased(Employee, name="manager")
    employee_manager_statement = (
        select(
            Employee.employee_id,
            Employee.first_name.label("employee_first_name"),
            Employee.last_name.label("employee_last_name"),
            Employee.job_title,
            manager.employee_id.label("manager_employee_id"),
            manager.first_name.label("manager_first_name"),
            manager.last_name.label("manager_last_name"),
        )
        .select_from(Employee)
        .outerjoin(manager, Employee.manager_id == manager.employee_id)
        .order_by(Employee.employee_id)
        .limit(15)
    )
    employees_with_manager_statement = (
        select(Employee.employee_id)
        .select_from(Employee)
        .join(manager, Employee.manager_id == manager.employee_id)
    )

    parent = aliased(Category, name="parent")
    category_parent_statement = (
        select(
            Category.category_id,
            Category.category_name,
            Category.parent_id,
            parent.category_name.label("parent_category"),
        )
        .select_from(Category)
        .outerjoin(parent, Category.parent_id == parent.category_id)
        .order_by(Category.category_id)
    )
    root_categories_statement = (
        select(Category.category_id, Category.category_name)
        .where(Category.parent_id.is_(None))
        .order_by(Category.category_id)
    )

    channels = select(Order.channel.label("channel")).distinct().subquery("channels")
    store_channel_grid_statement = (
        select(Store.store_name, channels.c.channel)
        .select_from(Store)
        .join(channels, true())
        .order_by(Store.store_name, channels.c.channel)
    )
    store_order_combinations_statement = (
        select(func.count()).select_from(Store).join(Order, true())
    )
    store_channel_counts_statement = (
        select(
            Store.store_name,
            channels.c.channel,
            func.count(Order.order_id).label("order_count"),
            func.count().label("joined_rows"),
        )
        .select_from(Store)
        .join(channels, true())
        .outerjoin(
            Order,
            and_(
                Order.store_id == Store.store_id,
                Order.channel == channels.c.channel,
            ),
        )
        .group_by(Store.store_id, Store.store_name, channels.c.channel)
        .order_by(Store.store_name, channels.c.channel)
    )

    with SessionLocal() as session:
        employee_rows = session.execute(employee_manager_statement).all()
        employees_with_manager_rows = session.execute(
            employees_with_manager_statement
        ).all()
        print(
            "Zaposleni i neposredni rukovodioci — "
            f"prikazano {len(employee_rows)} redova uz LIMIT; "
            f"{len(employees_with_manager_rows)} zaposlenih ima rukovodioca."
        )
        for employee_manager_row in employee_rows:
            print(employee_manager_row)

        category_rows = session.execute(category_parent_statement).all()
        root_category_rows = session.execute(root_categories_statement).all()
        print(
            "\nKategorije i neposredni roditelji — "
            f"{len(category_rows)} kategorija, "
            f"{len(root_category_rows)} vršnih kategorija."
        )
        for category_parent_row in category_rows:
            print(category_parent_row)

        store_channel_rows = session.execute(store_channel_grid_statement).all()
        print(
            "\nMreža prodavnica i kanala: "
            f"{len(store_channel_rows)} mogućih kombinacija."
        )
        for store_channel_row in store_channel_rows:
            print(store_channel_row)

        store_order_combinations = session.execute(
            store_order_combinations_statement
        ).scalar_one()
        print(
            "\nCROSS JOIN prodavnica i svih porudžbina: "
            f"{store_order_combinations} kombinacija."
        )

        store_channel_count_rows = session.execute(store_channel_counts_statement).all()
        print("\nBroj porudžbina po prodavnici i kanalu:")
        for store_channel_count_row in store_channel_count_rows:
            print(store_channel_count_row)


if __name__ == "__main__":
    main()
