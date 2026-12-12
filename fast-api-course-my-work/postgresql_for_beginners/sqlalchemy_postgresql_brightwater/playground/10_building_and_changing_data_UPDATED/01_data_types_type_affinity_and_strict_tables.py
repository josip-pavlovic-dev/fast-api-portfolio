from __future__ import annotations

from datetime import date
from decimal import Decimal

from sqlalchemy import (
    Boolean,
    Date,
    Integer,
    Numeric,
    String,
    cast,
    func,
    literal,
    select,
    text,
)
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Product


def main() -> None:
    parameter_types = select(
        func.pg_typeof(literal(42, type_=Integer())).label("python_integer"),
        func.pg_typeof(literal(Decimal("42.50"), type_=Numeric(10, 2))).label(
            "python_decimal"
        ),
        func.pg_typeof(literal("gift-card", type_=String())).label("python_string"),
        func.pg_typeof(literal(True, type_=Boolean())).label("python_boolean"),
        func.pg_typeof(literal(date(2025, 1, 1), type_=Date())).label("python_date"),
        func.pg_typeof(literal(None, type_=Integer())).label("typed_null"),
        func.pg_typeof(cast(literal("42", type_=String()), Integer)).label(
            "explicit_string_cast"
        ),
    )

    product_column_types = (
        select(
            func.pg_typeof(Product.unit_price).label("unit_price"),
            func.pg_typeof(Product.discontinued).label("discontinued"),
            func.pg_typeof(Product.attributes).label("attributes"),
        )
        .select_from(Product)
        .order_by(Product.product_id)
        .limit(1)
    )

    schema_columns = text("""
        SELECT
            table_name,
            column_name,
            data_type,
            udt_name,
            numeric_precision,
            numeric_scale,
            is_nullable
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND (
              (table_name = 'products'
               AND column_name IN (
                   'unit_price', 'unit_cost', 'discontinued', 'attributes'
               ))
              OR
              (table_name = 'orders'
               AND column_name IN ('order_date', 'shipped_date'))
          )
        ORDER BY table_name, ordinal_position
        """)

    with SessionLocal() as session:
        print("Tipovi PostgreSQL parametara:")
        print(session.execute(parameter_types).one())

        print("\nOsnovni tipovi Brightwater kolona:")
        print(session.execute(product_column_types).one())

        print("\nDeklarisani tipovi i numeric precision/scale:")
        for row in session.execute(schema_columns):
            print(row)


if __name__ == "__main__":
    main()
