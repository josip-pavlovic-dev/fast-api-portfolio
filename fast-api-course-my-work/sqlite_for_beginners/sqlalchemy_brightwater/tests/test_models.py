import sqlite3
from pathlib import Path

import pytest
from sqlalchemy import (
    CheckConstraint,
    DefaultClause,
    UniqueConstraint,
    create_engine,
    insert,
    inspect,
    select,
)
from sqlalchemy.engine import URL
from sqlalchemy.exc import OperationalError
from sqlalchemy.orm import Session, configure_mappers

from sqlalchemy_brightwater.db.base import Base
from sqlalchemy_brightwater.db.database import engine
from sqlalchemy_brightwater.models import (
    Category,
    Customer,
    Employee,
    Order,
    OrderItem,
    Product,
    Store,
)


def test_models_match_read_only_reference_schema() -> None:
    reference = (
        Path(__file__).resolve().parents[2]
        / "07_course_updates_intro/SQLite_course_lesson_files/brightwater.db"
    )
    reference_engine = create_engine(
        URL.create(
            "sqlite+pysqlite",
            database=reference.as_uri(),
            query={"mode": "ro", "uri": "true"},
        )
    )
    try:
        configure_mappers()
        inspector = inspect(reference_engine)
        assert set(inspector.get_table_names()) == set(Base.metadata.tables)
        for name, table in Base.metadata.tables.items():
            columns = {column["name"]: column for column in inspector.get_columns(name)}
            assert set(columns) == set(table.columns.keys())
            for column in table.columns:
                actual = columns[column.name]
                assert str(actual["type"]) == str(column.type)
                assert actual["nullable"] == column.nullable
                default = column.server_default
                assert default is None or isinstance(default, DefaultClause)
                assert actual["default"] == (
                    str(default.arg) if default is not None else None
                )
            assert inspector.get_pk_constraint(name)["constrained_columns"] == [
                column.name for column in table.primary_key.columns
            ]
            actual_fks = {
                (
                    tuple(fk["constrained_columns"]),
                    fk["referred_table"],
                    tuple(fk["referred_columns"]),
                )
                for fk in inspector.get_foreign_keys(name)
            }
            model_fks = {
                (
                    tuple(column.name for column in fk.columns),
                    fk.referred_table.name,
                    tuple(element.column.name for element in fk.elements),
                )
                for fk in table.foreign_key_constraints
            }
            assert actual_fks == model_fks
            assert {
                item["sqltext"] for item in inspector.get_check_constraints(name)
            } == {
                str(constraint.sqltext)
                for constraint in table.constraints
                if isinstance(constraint, CheckConstraint)
            }
            assert {
                tuple(item["column_names"])
                for item in inspector.get_unique_constraints(name)
            } == {
                tuple(column.name for column in constraint.columns)
                for constraint in table.constraints
                if isinstance(constraint, UniqueConstraint)
            }
    finally:
        reference_engine.dispose()


def test_relationships_and_types_in_memory() -> None:
    memory_engine = create_engine("sqlite:///:memory:")
    try:
        Base.metadata.create_all(memory_engine)
        with Session(memory_engine) as session:
            store = Store(
                store_name="Test", city="Austin", state="TX", opened_on="2025-01-01"
            )
            manager = Employee(
                first_name="Ana",
                last_name="A",
                job_title="Manager",
                hire_date="2025-01-01",
                salary=10,
            )
            employee = Employee(
                first_name="Mira",
                last_name="B",
                job_title="Staff",
                hire_date="2025-01-01",
                salary=10,
                manager=manager,
                store=store,
            )
            parent = Category(category_name="Kitchen")
            category = Category(category_name="Cookware", parent=parent)
            product = Product(
                sku="X",
                product_name="Pan",
                category=category,
                unit_price=10.5,
                unit_cost=5.0,
            )
            customer = Customer(first_name="Ivo", last_name="C", joined_on="2025-01-01")
            order = Order(
                customer=customer,
                store=store,
                channel="Store",
                order_date="2025-01-01",
                status="Delivered",
            )
            item = OrderItem(
                order=order, line_no=1, product=product, quantity=2, unit_price=10.5
            )
            session.add_all([employee, item])
            session.commit()
            session.expire_all()
            saved = session.scalars(select(OrderItem)).one()
            assert saved.product.category.parent is not None
            assert saved.product.category.parent.category_name == "Kitchen"
            assert saved.order.customer is not None
            assert saved.order.customer.first_name == "Ivo"
            assert saved.order.store is not None
            assert saved.order.store.employees[0].manager is not None
            assert saved.order.store.employees[0].manager.first_name == "Ana"
            assert saved.discount == 0.0
            assert saved.product.discontinued == 0
            assert saved.order.order_date == "2025-01-01"
    finally:
        memory_engine.dispose()


def test_read_only_url_blocks_writes_and_does_not_create_missing_file(
    tmp_path: Path,
) -> None:
    database = tmp_path / "practice.db"
    with sqlite3.connect(database) as connection:
        connection.execute(
            "CREATE TABLE stores (store_id INTEGER PRIMARY KEY, store_name TEXT, "
            "city TEXT, state TEXT, opened_on TEXT)"
        )
    test_engine = create_engine(engine.url.set(database=database.as_uri()))
    try:
        with Session(test_engine) as session:
            with pytest.raises(OperationalError, match="readonly"):
                session.execute(
                    insert(Store).values(
                        store_name="not saved", city="A", state="TX", opened_on="2025"
                    )
                )
            session.rollback()
    finally:
        test_engine.dispose()

    missing = tmp_path / "missing.db"
    missing_engine = create_engine(engine.url.set(database=missing.as_uri()))
    try:
        with pytest.raises(OperationalError):
            with missing_engine.connect():
                pass
        assert not missing.exists()
    finally:
        missing_engine.dispose()
