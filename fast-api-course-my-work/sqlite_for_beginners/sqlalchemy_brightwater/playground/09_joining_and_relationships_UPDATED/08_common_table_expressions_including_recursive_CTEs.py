from sqlalchemy import func, literal, select
from sqlalchemy.orm import aliased
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Category, Employee, Order, OrderItem, Store


def main() -> None:
    store_sales = (
        select(
            Order.store_id.label("store_id"),
            func.sum(
                OrderItem.quantity * OrderItem.unit_price * (1 - OrderItem.discount)
            ).label("revenue"),
        )
        .select_from(Order)
        .join(OrderItem, OrderItem.order_id == Order.order_id)
        .where(Order.store_id.is_not(None), Order.status != "Cancelled")
        .group_by(Order.store_id)
        .cte("store_sales")
    )
    sales_by_store = (
        select(
            Store.store_name,
            func.round(store_sales.c.revenue, 2).label("revenue"),
        )
        .join(store_sales, store_sales.c.store_id == Store.store_id)
        .order_by(store_sales.c.revenue.desc(), Store.store_id)
    )

    category_tree = (
        select(
            Category.category_id.label("category_id"),
            Category.category_name.label("path"),
            literal(0).label("depth"),
        )
        .where(Category.parent_id.is_(None))
        .cte("category_tree", recursive=True)
    )
    child = aliased(Category, name="child")
    category_tree = category_tree.union_all(
        select(
            child.category_id,
            category_tree.c.path + " > " + child.category_name,
            category_tree.c.depth + 1,
        )
        .select_from(child)
        .join(category_tree, child.parent_id == category_tree.c.category_id)
    )
    category_paths = select(
        category_tree.c.category_id, category_tree.c.path, category_tree.c.depth
    ).order_by(category_tree.c.path)

    employee_chain = (
        select(
            Employee.employee_id.label("employee_id"),
            literal(0).label("level"),
        )
        .where(Employee.manager_id.is_(None))
        .cte("employee_chain", recursive=True)
    )
    report = aliased(Employee, name="report")
    employee_chain = employee_chain.union_all(
        select(report.employee_id, employee_chain.c.level + 1)
        .select_from(report)
        .join(employee_chain, report.manager_id == employee_chain.c.employee_id)
    )
    employees_per_level = (
        select(employee_chain.c.level, func.count().label("employee_count"))
        .group_by(employee_chain.c.level)
        .order_by(employee_chain.c.level)
    )

    with SessionLocal() as session:
        print(session.execute(sales_by_store).all())
        print(session.execute(category_paths).all())
        print(session.execute(employees_per_level).all())


if __name__ == "__main__":
    main()
