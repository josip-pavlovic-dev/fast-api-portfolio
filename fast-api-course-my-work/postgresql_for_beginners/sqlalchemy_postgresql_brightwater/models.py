from __future__ import annotations

from datetime import date
from decimal import Decimal
from typing import Any

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Date,
    ForeignKey,
    Identity,
    Index,
    Integer,
    Numeric,
    Text,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db.base import Base


class Category(Base):
    __tablename__ = "categories"
    __table_args__ = (Index("ix_categories_parent_id", "parent_id"),)

    category_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    category_name: Mapped[str] = mapped_column(Text, unique=True)
    parent_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "categories.category_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )

    parent: Mapped[Category | None] = relationship(
        back_populates="children",
        remote_side=[category_id],
    )
    children: Mapped[list[Category]] = relationship(back_populates="parent")
    products: Mapped[list[Product]] = relationship(back_populates="category")


class Store(Base):
    __tablename__ = "stores"

    store_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    store_name: Mapped[str] = mapped_column(Text)
    city: Mapped[str] = mapped_column(Text)
    state: Mapped[str] = mapped_column(Text)
    opened_on: Mapped[date] = mapped_column(Date)
    sq_ft: Mapped[int | None] = mapped_column(Integer)

    employees: Mapped[list[Employee]] = relationship(back_populates="store")
    orders: Mapped[list[Order]] = relationship(back_populates="store")


class Supplier(Base):
    __tablename__ = "suppliers"

    supplier_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    supplier_name: Mapped[str] = mapped_column(Text)
    country: Mapped[str] = mapped_column(Text)

    products: Mapped[list[Product]] = relationship(back_populates="supplier")


class Customer(Base):
    __tablename__ = "customers"

    customer_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)
    email: Mapped[str | None] = mapped_column(Text)
    phone: Mapped[str | None] = mapped_column(Text)
    city: Mapped[str | None] = mapped_column(Text)
    state: Mapped[str | None] = mapped_column(Text)
    joined_on: Mapped[date] = mapped_column(Date)
    loyalty_tier: Mapped[str | None] = mapped_column(Text)

    orders: Mapped[list[Order]] = relationship(back_populates="customer")


class Employee(Base):
    __tablename__ = "employees"
    __table_args__ = (
        Index("ix_employees_store_id", "store_id"),
        Index("ix_employees_manager_id", "manager_id"),
    )

    employee_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)
    job_title: Mapped[str] = mapped_column(Text)
    store_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "stores.store_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    manager_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "employees.employee_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    hire_date: Mapped[date] = mapped_column(Date)
    salary: Mapped[int] = mapped_column(Integer)

    store: Mapped[Store | None] = relationship(back_populates="employees")
    manager: Mapped[Employee | None] = relationship(
        back_populates="reports",
        remote_side=[employee_id],
    )
    reports: Mapped[list[Employee]] = relationship(back_populates="manager")


class Product(Base):
    __tablename__ = "products"
    __table_args__ = (
        Index("ix_products_category_id", "category_id"),
        Index("ix_products_supplier_id", "supplier_id"),
        CheckConstraint("unit_price > 0", name="products_unit_price_check"),
    )

    product_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    sku: Mapped[str] = mapped_column(Text, unique=True)
    product_name: Mapped[str] = mapped_column(Text)
    category_id: Mapped[int] = mapped_column(
        ForeignKey(
            "categories.category_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    supplier_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "suppliers.supplier_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    unit_price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    unit_cost: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    discontinued: Mapped[bool] = mapped_column(
        Boolean,
        server_default=text("false"),
    )
    attributes: Mapped[Any | None] = mapped_column(JSONB)

    category: Mapped[Category] = relationship(back_populates="products")
    supplier: Mapped[Supplier | None] = relationship(back_populates="products")
    order_items: Mapped[list[OrderItem]] = relationship(back_populates="product")


class Order(Base):
    __tablename__ = "orders"
    __table_args__ = (
        Index("ix_orders_customer_id", "customer_id"),
        Index("ix_orders_store_id", "store_id"),
    )

    order_id: Mapped[int] = mapped_column(
        Integer, Identity(always=False), primary_key=True
    )
    customer_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "customers.customer_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    store_id: Mapped[int | None] = mapped_column(
        ForeignKey(
            "stores.store_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    channel: Mapped[str] = mapped_column(Text)
    order_date: Mapped[date] = mapped_column(Date)
    status: Mapped[str] = mapped_column(Text)
    shipped_date: Mapped[date | None] = mapped_column(Date)

    customer: Mapped[Customer | None] = relationship(back_populates="orders")
    store: Mapped[Store | None] = relationship(back_populates="orders")
    items: Mapped[list[OrderItem]] = relationship(back_populates="order")


class OrderItem(Base):
    __tablename__ = "order_items"
    __table_args__ = (
        Index("ix_order_items_product_id", "product_id"),
        CheckConstraint("quantity > 0", name="order_items_quantity_check"),
    )

    order_id: Mapped[int] = mapped_column(
        ForeignKey(
            "orders.order_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        ),
        primary_key=True,
    )
    line_no: Mapped[int] = mapped_column(Integer, primary_key=True)
    product_id: Mapped[int] = mapped_column(
        ForeignKey(
            "products.product_id",
            ondelete="NO ACTION",
            onupdate="NO ACTION",
        )
    )
    quantity: Mapped[int] = mapped_column(Integer)
    unit_price: Mapped[Decimal] = mapped_column(Numeric(10, 2))
    discount: Mapped[Decimal] = mapped_column(
        Numeric(5, 2),
        server_default=text("0"),
    )

    order: Mapped[Order] = relationship(back_populates="items")
    product: Mapped[Product] = relationship(back_populates="order_items")
