from sqlalchemy import (
    REAL,
    CheckConstraint,
    ForeignKey,
    Integer,
    Text,
    create_engine,
    select,
    text,
)
from sqlalchemy.orm import (
    DeclarativeBase,
    Mapped,
    Session,
    mapped_column,
)


class PracticeBase(DeclarativeBase):
    pass


class Customer(PracticeBase):
    __tablename__ = "customers"

    customer_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    first_name: Mapped[str] = mapped_column(Text, nullable=False)
    last_name: Mapped[str] = mapped_column(Text, nullable=False)


class Order(PracticeBase):
    __tablename__ = "orders"

    order_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    customer_id: Mapped[int] = mapped_column(
        ForeignKey("customers.customer_id"),
        nullable=False,
    )
    order_date: Mapped[str] = mapped_column(Text, nullable=False)
    channel: Mapped[str] = mapped_column(Text, nullable=False)
    status: Mapped[str] = mapped_column(Text, nullable=False)


class OrderItem(PracticeBase):
    __tablename__ = "order_items"
    __table_args__ = (CheckConstraint("quantity > 0", name="ck_order_items_quantity"),)

    item_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    order_id: Mapped[int] = mapped_column(
        ForeignKey("orders.order_id"),
        nullable=False,
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    unit_price: Mapped[float] = mapped_column(REAL, nullable=False)
    discount: Mapped[float] = mapped_column(REAL, nullable=False)


class Product(PracticeBase):
    __tablename__ = "products"

    product_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    unit_price: Mapped[float] = mapped_column(REAL, nullable=False)


class PriceLog(PracticeBase):
    __tablename__ = "price_log"

    log_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    product_id: Mapped[int] = mapped_column(Integer, nullable=False)
    old_price: Mapped[float] = mapped_column(REAL, nullable=False)
    new_price: Mapped[float] = mapped_column(REAL, nullable=False)
    changed_at: Mapped[str] = mapped_column(Text, nullable=False)


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    PracticeBase.metadata.create_all(engine)

    with Session(engine) as session:
        session.add_all(
            [
                Customer(
                    customer_id=1,
                    first_name="Ana",
                    last_name="Anić",
                ),
                Customer(
                    customer_id=2,
                    first_name="Mira",
                    last_name="Mirić",
                ),
                Order(
                    order_id=1001,
                    customer_id=1,
                    order_date="2026-11-10",
                    channel="Online",
                    status="Delivered",
                ),
                Order(
                    order_id=1002,
                    customer_id=1,
                    order_date="2026-11-12",
                    channel="Phone",
                    status="Delivered",
                ),
                Order(
                    order_id=1003,
                    customer_id=2,
                    order_date="2026-11-15",
                    channel="Store",
                    status="Pending",
                ),
                OrderItem(
                    order_id=1001,
                    quantity=2,
                    unit_price=50,
                    discount=0.10,
                ),
                OrderItem(
                    order_id=1001,
                    quantity=1,
                    unit_price=30,
                    discount=0,
                ),
                OrderItem(
                    order_id=1002,
                    quantity=1,
                    unit_price=20,
                    discount=0,
                ),
                OrderItem(
                    order_id=1003,
                    quantity=3,
                    unit_price=10,
                    discount=0.10,
                ),
                Product(product_id=1, unit_price=39.99),
            ]
        )
        session.commit()

    with engine.begin() as connection:
        connection.exec_driver_sql("""
            CREATE VIEW v_order_totals AS
            SELECT
                o.order_id,
                o.order_date,
                o.channel,
                o.status,
                ROUND(
                    SUM(
                        oi.quantity
                        * oi.unit_price
                        * (1 - oi.discount)
                    ),
                    2
                ) AS total
            FROM orders AS o
            JOIN order_items AS oi
                ON oi.order_id = o.order_id
            GROUP BY
                o.order_id,
                o.order_date,
                o.channel,
                o.status
            """)
        connection.exec_driver_sql("""
            CREATE VIEW v_customer_orders AS
            SELECT
                c.customer_id,
                c.first_name,
                c.last_name,
                COUNT(o.order_id) AS orders
            FROM customers AS c
            LEFT JOIN orders AS o
                ON o.customer_id = c.customer_id
            GROUP BY
                c.customer_id,
                c.first_name,
                c.last_name
            """)
        connection.exec_driver_sql("""
            CREATE TRIGGER trg_price_log
            AFTER UPDATE OF unit_price ON products
            WHEN OLD.unit_price IS NOT NEW.unit_price
            BEGIN
                INSERT INTO price_log (
                    product_id,
                    old_price,
                    new_price,
                    changed_at
                )
                VALUES (
                    OLD.product_id,
                    OLD.unit_price,
                    NEW.unit_price,
                    datetime('now')
                );
            END;
            """)

    with Session(engine) as session:
        order_totals = session.execute(
            text("""
                SELECT *
                FROM v_order_totals
                WHERE status = :status
                ORDER BY order_id
                """),
            {"status": "Delivered"},
        ).all()
        print("Delivered porudžbine:")
        for row in order_totals:
            print(tuple(row))

        customer_orders = session.execute(text("""
                SELECT
                    customer_id,
                    first_name,
                    last_name,
                    orders
                FROM v_customer_orders
                ORDER BY orders DESC, customer_id
                """)).all()
        print("Kupci i broj porudžbina:")
        for row in customer_orders:
            print(tuple(row))

        product = session.get(Product, 1)
        if product is None:
            raise LookupError("Proizvod 1 nije pronađen")

        product.unit_price = 42.99
        session.commit()

        product = session.get(Product, 1)
        if product is None:
            raise LookupError("Proizvod 1 nije pronađen posle prvog upisa")

        product.unit_price = 42.99
        session.commit()

        price_log_rows = session.scalars(
            select(PriceLog).order_by(PriceLog.log_id)
        ).all()
        print("Dnevnik promena cene:")
        for price_log in price_log_rows:
            print(
                price_log.product_id,
                price_log.old_price,
                price_log.new_price,
                price_log.changed_at,
            )

    engine.dispose()


if __name__ == "__main__":
    main()
