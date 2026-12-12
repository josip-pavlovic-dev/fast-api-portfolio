from sqlalchemy import Integer, any_, func, literal, select
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.orm import aliased
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
    Category,
    Customer,
    Employee,
    Order,
    OrderItem,
    Store,
)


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

    frequent_customers = (
        select(
            Order.customer_id.label("customer_id"),
            func.count().label("order_count"),
        )
        .where(Order.customer_id.is_not(None))
        .group_by(Order.customer_id)
        .having(func.count() >= 12)
        .cte("frequent_customers")
    )
    frequent_customer_rows = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            frequent_customers.c.order_count,
        )
        .join(
            frequent_customers,
            Customer.customer_id == frequent_customers.c.customer_id,
        )
        .order_by(frequent_customers.c.order_count.desc(), Customer.customer_id)
    )

    category_tree = (
        select(
            Category.category_id.label("category_id"),
            Category.category_name.label("path"),
            literal(0).label("depth"),
            func.array_append(
                literal([], type_=ARRAY(Integer)),
                Category.category_id,
            ).label("visited_ids"),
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
            func.array_append(category_tree.c.visited_ids, child.category_id),
        )
        .select_from(child)
        .join(category_tree, child.parent_id == category_tree.c.category_id)
        .where(~(child.category_id == any_(category_tree.c.visited_ids)))
    )
    category_paths = select(
        category_tree.c.category_id,
        category_tree.c.path,
        category_tree.c.depth,
    ).order_by(category_tree.c.path)
    deep_categories = (
        select(
            category_tree.c.category_id,
            category_tree.c.path,
            category_tree.c.depth,
        )
        .where(category_tree.c.depth == 2)
        .order_by(category_tree.c.path)
    )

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
        print("Prihod po prodavnici:")
        for store_sales_row in session.execute(sales_by_store):
            print(store_sales_row)

        print("\nČesti kupci:")
        for frequent_customer_row in session.execute(frequent_customer_rows):
            print(frequent_customer_row)

        print("\nPutanje kroz kategorije:")
        for category_path_row in session.execute(category_paths):
            print(category_path_row)

        print("\nKategorije na dubini 2:")
        for deep_category_row in session.execute(deep_categories):
            print(deep_category_row)

        print("\nBroj zaposlenih po nivou:")
        for employee_level_row in session.execute(employees_per_level):
            print(employee_level_row)


if __name__ == "__main__":
    main()
