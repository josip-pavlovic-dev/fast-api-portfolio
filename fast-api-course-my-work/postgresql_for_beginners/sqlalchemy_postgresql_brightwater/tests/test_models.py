from datetime import date
from decimal import Decimal

from sqlalchemy import (
    CheckConstraint,
    Date,
    Numeric,
    Text,
    UniqueConstraint,
    func,
    inspect,
    select,
    text,
)
from sqlalchemy.orm import configure_mappers

from sqlalchemy_postgresql_brightwater.db.base import Base
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal, engine
from sqlalchemy_postgresql_brightwater.models import Category, Product, Store

IDENTITY_COLUMNS = {
    "categories": "category_id",
    "customers": "customer_id",
    "employees": "employee_id",
    "orders": "order_id",
    "products": "product_id",
    "stores": "store_id",
    "suppliers": "supplier_id",
}


def test_models_match_postgresql_brightwater_schema() -> None:
    configure_mappers()
    inspector = inspect(engine)
    assert set(inspector.get_table_names(schema="public")) == set(Base.metadata.tables)

    for table_name, table in Base.metadata.tables.items():
        actual_columns = {
            column["name"]: column
            for column in inspector.get_columns(table_name, schema="public")
        }
        assert set(actual_columns) == set(table.columns.keys())

        for column in table.columns:
            actual = actual_columns[column.name]
            actual_type = actual["type"]
            assert isinstance(actual_type, type(column.type))
            if isinstance(column.type, Text):
                assert isinstance(actual_type, Text)
            elif isinstance(column.type, Numeric):
                assert isinstance(actual_type, Numeric)
                assert actual_type.precision == column.type.precision
                assert actual_type.scale == column.type.scale
            elif isinstance(column.type, Date):
                assert isinstance(actual_type, Date)
            assert actual["nullable"] == column.nullable

        assert inspector.get_pk_constraint(table_name, schema="public")[
            "constrained_columns"
        ] == [column.name for column in table.primary_key.columns]

        actual_foreign_keys = {
            (
                tuple(foreign_key["constrained_columns"]),
                foreign_key["referred_table"],
                tuple(foreign_key["referred_columns"]),
            )
            for foreign_key in inspector.get_foreign_keys(table_name, schema="public")
        }
        model_foreign_keys = {
            (
                tuple(column.name for column in foreign_key.columns),
                foreign_key.referred_table.name,
                tuple(element.column.name for element in foreign_key.elements),
            )
            for foreign_key in table.foreign_key_constraints
        }
        assert actual_foreign_keys == model_foreign_keys

        actual_unique_constraints = {
            tuple(constraint["column_names"])
            for constraint in inspector.get_unique_constraints(
                table_name, schema="public"
            )
        }
        model_unique_constraints = {
            tuple(column.name for column in constraint.columns)
            for constraint in table.constraints
            if isinstance(constraint, UniqueConstraint)
        }
        assert actual_unique_constraints == model_unique_constraints

        actual_checks = {
            constraint["name"]
            for constraint in inspector.get_check_constraints(
                table_name, schema="public"
            )
        }
        model_checks = {
            constraint.name
            for constraint in table.constraints
            if isinstance(constraint, CheckConstraint)
        }
        assert actual_checks == model_checks

        actual_indexes = {
            index["name"]
            for index in inspector.get_indexes(table_name, schema="public")
            if not index.get("duplicates_constraint")
        }
        assert actual_indexes == {index.name for index in table.indexes}

    for table_name, column_name in IDENTITY_COLUMNS.items():
        columns = {
            column["name"]: column
            for column in inspector.get_columns(table_name, schema="public")
        }
        identity = columns[column_name].get("identity")
        assert identity is not None
        assert identity["always"] is False


def test_orm_reads_brightwater_data_in_read_only_transactions() -> None:
    with SessionLocal() as session:
        connection = session.connection()
        assert (
            connection.exec_driver_sql("SHOW transaction_read_only").scalar_one()
            == "on"
        )
        assert connection.execute(text("""
                SELECT current_database(), current_setting('port')
                """)).one() == ("brightwater_postgresql_practice", "5433")
        assert session.scalar(select(func.count()).select_from(Product)) == 60

        product = session.scalar(select(Product).order_by(Product.product_id).limit(1))
        assert product is not None
        assert isinstance(product.unit_price, Decimal)
        assert product.category is not None

        category = session.scalar(
            select(Category)
            .where(Category.parent_id.is_not(None))
            .order_by(Category.category_id)
            .limit(1)
        )
        assert category is not None
        assert category.parent is not None

        store = session.scalar(select(Store).order_by(Store.store_id).limit(1))
        assert store is not None
        assert isinstance(store.opened_on, date)
