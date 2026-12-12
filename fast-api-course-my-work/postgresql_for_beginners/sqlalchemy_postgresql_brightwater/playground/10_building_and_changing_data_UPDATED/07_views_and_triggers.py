from __future__ import annotations

from datetime import date, datetime
from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Identity,
    Integer,
    MetaData,
    Numeric,
    String,
    Text,
    create_engine,
    insert,
    select,
    text,
    update,
)
from sqlalchemy.engine import URL
from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column
from sqlalchemy.pool import NullPool

database_url = URL.create(
    "postgresql+psycopg",
    database="sql_learning",
    query={"host": "/var/run/postgresql", "port": "5433"},
)


class Base(DeclarativeBase):
    metadata = MetaData()


class Customer(Base):
    __tablename__ = "lesson07_customers"
    __table_args__ = {"prefixes": ["TEMPORARY"]}

    customer_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    first_name: Mapped[str] = mapped_column(String(80), nullable=False)
    last_name: Mapped[str] = mapped_column(String(80), nullable=False)


class Order(Base):
    __tablename__ = "lesson07_orders"
    __table_args__ = {"prefixes": ["TEMPORARY"]}

    order_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    customer_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("lesson07_customers.customer_id"),
        nullable=False,
    )
    order_date: Mapped[date] = mapped_column(Date, nullable=False)
    channel: Mapped[str] = mapped_column(String(20), nullable=False)
    status: Mapped[str] = mapped_column(String(20), nullable=False)


class OrderItem(Base):
    __tablename__ = "lesson07_order_items"
    __table_args__ = (
        CheckConstraint("quantity > 0", name="ck_lesson07_order_items_quantity"),
        CheckConstraint(
            "discount >= 0 AND discount < 1",
            name="ck_lesson07_order_items_discount",
        ),
        {"prefixes": ["TEMPORARY"]},
    )

    item_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
    )
    order_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("lesson07_orders.order_id"),
        nullable=False,
    )
    quantity: Mapped[int] = mapped_column(Integer, nullable=False)
    unit_price: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    discount: Mapped[Decimal] = mapped_column(Numeric(5, 4), nullable=False)


class Product(Base):
    __tablename__ = "lesson07_products"
    __table_args__ = (
        CheckConstraint(
            "unit_price >= 0",
            name="ck_lesson07_products_unit_price",
        ),
        {"prefixes": ["TEMPORARY"]},
    )

    product_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=False),
        primary_key=True,
    )
    product_name: Mapped[str] = mapped_column(Text, nullable=False)
    unit_price: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)


class PriceLog(Base):
    __tablename__ = "lesson07_price_log"
    __table_args__ = {"prefixes": ["TEMPORARY"]}

    log_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
    )
    product_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey("lesson07_products.product_id"),
        nullable=False,
    )
    old_price: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    new_price: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    changed_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        nullable=False,
    )


def main() -> None:
    engine = create_engine(
        database_url,
        pool_pre_ping=True,
        poolclass=NullPool,
    )

    try:
        with engine.connect() as connection:
            database_name = connection.scalar(text("SELECT current_database()"))
            port = connection.scalar(text("SELECT current_setting('port')"))
            if database_name != "sql_learning" or port != "5433":
                raise RuntimeError(
                    "Primer ocekuje sql_learning na PostgreSQL portu 5433; "
                    f"baza={database_name!r}, port={port!r}."
                )
            connection.rollback()
            print(f"Ciljna PostgreSQL baza: {database_name}, port: {port}")

            with connection.begin():
                Base.metadata.create_all(connection)
                connection.execute(
                    insert(Customer),
                    [
                        {
                            "customer_id": 1,
                            "first_name": "Ana",
                            "last_name": "Anic",
                        },
                        {
                            "customer_id": 2,
                            "first_name": "Mira",
                            "last_name": "Miric",
                        },
                        {
                            "customer_id": 3,
                            "first_name": "Darko",
                            "last_name": "Lazic",
                        },
                    ],
                )
                connection.execute(
                    insert(Order),
                    [
                        {
                            "order_id": 1001,
                            "customer_id": 1,
                            "order_date": date(2026, 11, 10),
                            "channel": "Online",
                            "status": "Delivered",
                        },
                        {
                            "order_id": 1002,
                            "customer_id": 1,
                            "order_date": date(2026, 11, 12),
                            "channel": "Phone",
                            "status": "Delivered",
                        },
                        {
                            "order_id": 1003,
                            "customer_id": 2,
                            "order_date": date(2026, 11, 15),
                            "channel": "Store",
                            "status": "Pending",
                        },
                    ],
                )
                connection.execute(
                    insert(OrderItem),
                    [
                        {
                            "order_id": 1001,
                            "quantity": 2,
                            "unit_price": Decimal("50.00"),
                            "discount": Decimal("0.1000"),
                        },
                        {
                            "order_id": 1001,
                            "quantity": 1,
                            "unit_price": Decimal("30.00"),
                            "discount": Decimal("0.0000"),
                        },
                        {
                            "order_id": 1002,
                            "quantity": 1,
                            "unit_price": Decimal("20.00"),
                            "discount": Decimal("0.0000"),
                        },
                        {
                            "order_id": 1003,
                            "quantity": 3,
                            "unit_price": Decimal("10.00"),
                            "discount": Decimal("0.1000"),
                        },
                    ],
                )
                connection.execute(
                    insert(Product),
                    [
                        {
                            "product_id": 1,
                            "product_name": "Notebook",
                            "unit_price": Decimal("39.99"),
                            "active": True,
                        },
                        {
                            "product_id": 2,
                            "product_name": "Desk lamp",
                            "unit_price": Decimal("24.50"),
                            "active": True,
                        },
                    ],
                )
                connection.exec_driver_sql("""
                    CREATE TEMP VIEW lesson07_order_totals AS
                    SELECT
                        o.order_id,
                        o.order_date,
                        o.channel,
                        o.status,
                        ROUND(
                            SUM(
                                oi.quantity::numeric
                                * oi.unit_price
                                * (1 - oi.discount)
                            ),
                            2
                        ) AS total
                    FROM lesson07_orders AS o
                    JOIN lesson07_order_items AS oi
                        ON oi.order_id = o.order_id
                    GROUP BY
                        o.order_id,
                        o.order_date,
                        o.channel,
                        o.status
                    """)
                connection.exec_driver_sql("""
                    CREATE TEMP VIEW lesson07_customer_orders AS
                    SELECT
                        c.customer_id,
                        c.first_name,
                        c.last_name,
                        COUNT(o.order_id) AS order_count
                    FROM lesson07_customers AS c
                    LEFT JOIN lesson07_orders AS o
                        ON o.customer_id = c.customer_id
                    GROUP BY
                        c.customer_id,
                        c.first_name,
                        c.last_name
                    """)
                connection.exec_driver_sql("""
                    CREATE TEMP VIEW lesson07_active_products AS
                    SELECT
                        product_id,
                        product_name,
                        unit_price,
                        active
                    FROM lesson07_products
                    WHERE active IS TRUE
                    WITH LOCAL CHECK OPTION
                    """)
                connection.exec_driver_sql("""
                    CREATE FUNCTION pg_temp.lesson07_log_price_change()
                    RETURNS trigger
                    LANGUAGE plpgsql
                    AS $function$
                    BEGIN
                        INSERT INTO pg_temp.lesson07_price_log (
                            product_id,
                            old_price,
                            new_price,
                            changed_at
                        )
                        VALUES (
                            OLD.product_id,
                            OLD.unit_price,
                            NEW.unit_price,
                            statement_timestamp()
                        );
                        RETURN NULL;
                    END;
                    $function$
                    """)
                connection.exec_driver_sql("""
                    CREATE TRIGGER lesson07_price_change_audit
                    AFTER UPDATE OF unit_price ON pg_temp.lesson07_products
                    FOR EACH ROW
                    WHEN (OLD.unit_price IS DISTINCT FROM NEW.unit_price)
                    EXECUTE FUNCTION pg_temp.lesson07_log_price_change()
                    """)

            with Session(bind=connection) as session:
                with session.begin():
                    order_totals = session.execute(text("""
                            SELECT order_id, channel, total
                            FROM pg_temp.lesson07_order_totals
                            ORDER BY order_id
                            """)).all()
                    expected_totals = [
                        (1001, "Online", Decimal("120.00")),
                        (1002, "Phone", Decimal("20.00")),
                        (1003, "Store", Decimal("27.00")),
                    ]
                    if [tuple(row) for row in order_totals] != expected_totals:
                        raise RuntimeError(
                            "Pogled ukupnih vrednosti nije vratio ocekivane redove."
                        )
                    print("Ukupne vrednosti:", [tuple(row) for row in order_totals])

                    customer_orders = session.execute(text("""
                            SELECT customer_id, order_count
                            FROM pg_temp.lesson07_customer_orders
                            ORDER BY customer_id
                            """)).all()
                    expected_customer_orders = [(1, 2), (2, 1), (3, 0)]
                    if [tuple(row) for row in customer_orders] != (
                        expected_customer_orders
                    ):
                        raise RuntimeError(
                            "Pogled kupaca nije sacuvao kupca bez porudzbina."
                        )
                    print(
                        "Broj porudzbina po kupcu:",
                        [tuple(row) for row in customer_orders],
                    )

                with session.begin():
                    session.execute(text("""
                            UPDATE pg_temp.lesson07_order_items
                            SET quantity = 3
                            WHERE item_id = 1
                            """))
                    changed_total = session.scalar(text("""
                            SELECT total
                            FROM pg_temp.lesson07_order_totals
                            WHERE order_id = 1001
                            """))
                    if changed_total != Decimal("165.00"):
                        raise RuntimeError(
                            "Obican view nije prikazao promenu osnovne tabele."
                        )
                    session.execute(text("""
                            UPDATE pg_temp.lesson07_order_items
                            SET quantity = 2
                            WHERE item_id = 1
                            """))
                    print("Zbir posle izmene osnovne tabele:", changed_total)

                with session.begin():
                    try:
                        with session.begin_nested():
                            session.execute(text("""
                                    UPDATE pg_temp.lesson07_active_products
                                    SET active = false
                                    WHERE product_id = 1
                                    """))
                    except DBAPIError as error:
                        if getattr(error.orig, "sqlstate", None) != "44000":
                            raise
                        print(
                            "CHECK OPTION je ocekivano odbio deaktiviranje "
                            "proizvoda."
                        )
                    else:
                        raise RuntimeError(
                            "CHECK OPTION je dozvolio red da nestane iz pogleda."
                        )

                    active_product = session.execute(text("""
                            SELECT product_id, active
                            FROM pg_temp.lesson07_active_products
                            WHERE product_id = 1
                            """)).one()
                    if tuple(active_product) != (1, True):
                        raise RuntimeError(
                            "Rollback savepoint-a nije sacuvao aktivni proizvod."
                        )

                with session.begin():
                    updated_product_id = session.scalar(
                        text("""
                            UPDATE pg_temp.lesson07_active_products
                            SET unit_price = :new_price
                            WHERE product_id = :product_id
                            RETURNING product_id
                            """),
                        params={
                            "new_price": Decimal("42.99"),
                            "product_id": 1,
                        },
                    )
                    if updated_product_id != 1:
                        raise RuntimeError(
                            "Updatable view nije izmenio tacno jedan proizvod."
                        )

                with session.begin():
                    updated_product_id = session.scalar(
                        update(Product)
                        .where(Product.product_id == 1)
                        .values(unit_price=Decimal("42.99"))
                        .returning(Product.product_id)
                    )
                    if updated_product_id != 1:
                        raise RuntimeError(
                            "Core UPDATE nije obradio tacno jedan proizvod."
                        )

                with session.begin():
                    price_logs = session.scalars(
                        select(PriceLog).order_by(PriceLog.log_id)
                    ).all()
                    if len(price_logs) != 1:
                        raise RuntimeError(
                            "Trigger treba da napravi jedan log samo za promenu."
                        )
                    price_log = price_logs[0]
                    if (
                        price_log.product_id != 1
                        or price_log.old_price != Decimal("39.99")
                        or price_log.new_price != Decimal("42.99")
                    ):
                        raise RuntimeError(
                            "Trigger nije sacuvao ocekivane OLD i NEW cene."
                        )
                    print(
                        "Audit log:",
                        price_log.product_id,
                        price_log.old_price,
                        price_log.new_price,
                        price_log.changed_at,
                    )

            with connection.begin():
                connection.exec_driver_sql(
                    "DROP TRIGGER lesson07_price_change_audit "
                    "ON pg_temp.lesson07_products"
                )
                connection.exec_driver_sql(
                    "DROP FUNCTION pg_temp.lesson07_log_price_change()"
                )
                connection.exec_driver_sql("DROP VIEW pg_temp.lesson07_active_products")
                connection.exec_driver_sql("DROP VIEW pg_temp.lesson07_customer_orders")
                connection.exec_driver_sql("DROP VIEW pg_temp.lesson07_order_totals")
                Base.metadata.drop_all(connection)

            print("Privremene tabele, pogledi, trigger i funkcija su uklonjeni.")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
