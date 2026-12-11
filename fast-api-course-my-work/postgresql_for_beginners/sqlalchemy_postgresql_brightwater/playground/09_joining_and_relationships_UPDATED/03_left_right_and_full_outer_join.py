from datetime import date

from sqlalchemy import func, or_, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import (
    Customer,
    Employee,
    Order,
    OrderItem,
    Product,
    Store,
    Supplier,
)


def main() -> None:
    october_start = date(2026, 10, 1)
    november_start = date(2026, 11, 1)

    products_without_order_items_statement = (
        select(Product.product_id, Product.product_name, OrderItem.order_id)
        .select_from(Product)
        .outerjoin(Product.order_items)
        .where(OrderItem.order_id.is_(None))
        .order_by(Product.product_id)
    )
    customers_with_october_orders_statement = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Order.order_id,
            Order.order_date,
        )
        .select_from(Customer)
        .outerjoin(
            Customer.orders.and_(
                Order.order_date >= october_start,
                Order.order_date < november_start,
            )
        )
        .order_by(Customer.customer_id, Order.order_id)
    )
    customers_filtered_in_where_statement = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Order.order_id,
            Order.order_date,
        )
        .select_from(Customer)
        .outerjoin(Customer.orders)
        .where(
            Order.order_date >= october_start,
            Order.order_date < november_start,
        )
        .order_by(Customer.customer_id, Order.order_id)
    )
    customers_without_october_orders_statement = (
        select(Customer.customer_id, Customer.first_name, Customer.last_name)
        .select_from(Customer)
        .outerjoin(
            Customer.orders.and_(
                Order.order_date >= october_start,
                Order.order_date < november_start,
            )
        )
        .where(Order.order_id.is_(None))
        .order_by(Customer.customer_id)
    )
    orders_with_optional_customers_statement = (
        select(
            Order.order_id,
            Order.customer_id.label("order_customer_id"),
            Customer.customer_id.label("matched_customer_id"),
            Customer.first_name,
            Customer.last_name,
        )
        .select_from(Order)
        .outerjoin(Order.customer)
        .order_by(Customer.customer_id.asc().nulls_first(), Order.order_id)
        .limit(10)
    )
    order_customer_counts_statement = (
        select(
            func.count(Order.order_id).label("all_orders"),
            func.count(Customer.customer_id).label("orders_with_customer"),
        )
        .select_from(Order)
        .outerjoin(Order.customer)
    )
    products_without_suppliers_statement = (
        select(
            Product.product_id,
            Product.product_name,
            Supplier.supplier_id,
            Supplier.supplier_name,
        )
        .select_from(Product)
        .join(
            Supplier,
            Supplier.supplier_id == Product.supplier_id,
            full=True,
        )
        .where(
            or_(
                Product.product_id.is_(None),
                Supplier.supplier_id.is_(None),
            )
        )
        .order_by(Product.product_id, Supplier.supplier_id)
    )
    stores_with_employees_statement = (
        select(
            Store.store_id,
            Store.store_name,
            Employee.employee_id,
            Employee.first_name,
            Employee.last_name,
        )
        .select_from(Store)
        .outerjoin(Store.employees)
        .order_by(Store.store_id, Employee.employee_id)
    )
    stores_without_employees_statement = (
        select(Store.store_id, Store.store_name)
        .select_from(Store)
        .outerjoin(Store.employees)
        .where(Employee.employee_id.is_(None))
        .order_by(Store.store_id)
    )

    with SessionLocal() as session:
        product_rows = session.execute(products_without_order_items_statement).all()
        print("Proizvodi bez stavki porudžbine:")
        for product_row in product_rows:
            print(product_row)

        october_customer_rows = session.execute(
            customers_with_october_orders_statement
        ).all()
        matched_october_rows = [
            customer_order_row
            for customer_order_row in october_customer_rows
            if customer_order_row.order_id is not None
        ]
        unmatched_october_rows = [
            customer_without_order_row
            for customer_without_order_row in october_customer_rows
            if customer_without_order_row.order_id is None
        ]
        customers_with_october_orders = {
            customer_order_match.customer_id
            for customer_order_match in matched_october_rows
        }
        print(
            "\nSvi kupci i oktobarske porudžbine — "
            f"{len(october_customer_rows)} redova, "
            f"{len(customers_with_october_orders)} kupaca sa porudžbinom, "
            f"{len(unmatched_october_rows)} bez porudžbine."
        )
        for october_customer_row in october_customer_rows[:5]:
            print(october_customer_row)

        where_filtered_rows = session.execute(
            customers_filtered_in_where_statement
        ).all()
        customers_in_where_result = {
            where_customer_row.customer_id for where_customer_row in where_filtered_rows
        }
        print(
            "\nFilter u WHERE-u zadržava samo "
            f"{len(where_filtered_rows)} redova i "
            f"{len(customers_in_where_result)} kupaca."
        )

        customers_without_october_rows = session.execute(
            customers_without_october_orders_statement
        ).all()
        print(
            "\nKupci bez oktobarske porudžbine: "
            f"{len(customers_without_october_rows)}."
        )
        for customer_without_october_row in customers_without_october_rows[:5]:
            print(customer_without_october_row)

        order_customer_counts = session.execute(order_customer_counts_statement).one()
        print(
            "\nOrders LEFT JOIN customers — "
            f"{order_customer_counts.all_orders} ukupno, "
            f"{order_customer_counts.orders_with_customer} sa poklapanjem, "
            f"{order_customer_counts.all_orders - order_customer_counts.orders_with_customer} "
            "bez kupca."
        )
        for optional_customer_row in session.execute(
            orders_with_optional_customers_statement
        ):
            print(optional_customer_row)

        product_supplier_rows = session.execute(
            products_without_suppliers_statement
        ).all()
        print("\nNepoklopljeni redovi iz FULL OUTER JOIN-a proizvoda i dobavljača:")
        for product_supplier_row in product_supplier_rows:
            print(product_supplier_row)

        store_employee_rows = session.execute(stores_with_employees_statement).all()
        stores_without_employee_rows = session.execute(
            stores_without_employees_statement
        ).all()
        print(
            "\nProdavnice i zaposleni: "
            f"{len(store_employee_rows)} povezanih redova; "
            f"{len(stores_without_employee_rows)} prodavnica bez zaposlenih."
        )


if __name__ == "__main__":
    main()
