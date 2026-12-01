from __future__ import annotations

from sqlalchemy import CheckConstraint, ForeignKey, Integer, REAL, Text, text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from .db.base import Base


class Store(Base):
    __tablename__ = "stores"

    store_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    store_name: Mapped[str] = mapped_column(Text)
    city: Mapped[str] = mapped_column(Text)
    state: Mapped[str] = mapped_column(Text)
    opened_on: Mapped[str] = mapped_column(Text)
    sq_ft: Mapped[int | None] = mapped_column(Integer)

    employees: Mapped[list[Employee]] = relationship(back_populates="store")
    orders: Mapped[list[Order]] = relationship(back_populates="store")


class Employee(Base):
    __tablename__ = "employees"

    employee_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)
    job_title: Mapped[str] = mapped_column(Text)
    store_id: Mapped[int | None] = mapped_column(ForeignKey("stores.store_id"))
    manager_id: Mapped[int | None] = mapped_column(ForeignKey("employees.employee_id"))
    hire_date: Mapped[str] = mapped_column(Text)
    salary: Mapped[int] = mapped_column(Integer)

    store: Mapped[Store | None] = relationship(back_populates="employees")
    manager: Mapped[Employee | None] = relationship(
        back_populates="reports", remote_side=[employee_id]
    )
    reports: Mapped[list[Employee]] = relationship(back_populates="manager")


class Category(Base):
    __tablename__ = "categories"

    category_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    category_name: Mapped[str] = mapped_column(Text, unique=True)
    parent_id: Mapped[int | None] = mapped_column(ForeignKey("categories.category_id"))

    parent: Mapped[Category | None] = relationship(
        back_populates="children", remote_side=[category_id]
    )
    children: Mapped[list[Category]] = relationship(back_populates="parent")
    products: Mapped[list[Product]] = relationship(back_populates="category")


class Supplier(Base):
    __tablename__ = "suppliers"

    supplier_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    supplier_name: Mapped[str] = mapped_column(Text)
    country: Mapped[str] = mapped_column(Text)

    products: Mapped[list[Product]] = relationship(back_populates="supplier")


class Product(Base):
    __tablename__ = "products"
    __table_args__ = (CheckConstraint("unit_price > 0"),)

    product_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    sku: Mapped[str] = mapped_column(Text, unique=True)
    product_name: Mapped[str] = mapped_column(Text)
    category_id: Mapped[int] = mapped_column(ForeignKey("categories.category_id"))
    supplier_id: Mapped[int | None] = mapped_column(ForeignKey("suppliers.supplier_id"))
    unit_price: Mapped[float] = mapped_column(REAL)
    unit_cost: Mapped[float] = mapped_column(REAL)
    discontinued: Mapped[int] = mapped_column(Integer, server_default=text("0"))
    attributes: Mapped[str | None] = mapped_column(Text)

    category: Mapped[Category] = relationship(back_populates="products")
    supplier: Mapped[Supplier | None] = relationship(back_populates="products")
    order_items: Mapped[list[OrderItem]] = relationship(back_populates="product")


class Customer(Base):
    __tablename__ = "customers"

    customer_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    first_name: Mapped[str] = mapped_column(Text)
    last_name: Mapped[str] = mapped_column(Text)
    email: Mapped[str | None] = mapped_column(Text)
    phone: Mapped[str | None] = mapped_column(Text)
    city: Mapped[str | None] = mapped_column(Text)
    state: Mapped[str | None] = mapped_column(Text)
    joined_on: Mapped[str] = mapped_column(Text)
    loyalty_tier: Mapped[str | None] = mapped_column(Text)

    orders: Mapped[list[Order]] = relationship(back_populates="customer")


class Order(Base):
    __tablename__ = "orders"

    order_id: Mapped[int] = mapped_column(Integer, primary_key=True, nullable=True)
    customer_id: Mapped[int | None] = mapped_column(ForeignKey("customers.customer_id"))
    store_id: Mapped[int | None] = mapped_column(ForeignKey("stores.store_id"))
    channel: Mapped[str] = mapped_column(Text)
    order_date: Mapped[str] = mapped_column(Text)
    status: Mapped[str] = mapped_column(Text)
    shipped_date: Mapped[str | None] = mapped_column(Text)

    customer: Mapped[Customer | None] = relationship(back_populates="orders")
    store: Mapped[Store | None] = relationship(back_populates="orders")
    items: Mapped[list[OrderItem]] = relationship(back_populates="order")


class OrderItem(Base):
    __tablename__ = "order_items"
    __table_args__ = (CheckConstraint("quantity > 0"),)

    order_id: Mapped[int] = mapped_column(
        ForeignKey("orders.order_id"), primary_key=True
    )
    line_no: Mapped[int] = mapped_column(Integer, primary_key=True)
    product_id: Mapped[int] = mapped_column(ForeignKey("products.product_id"))
    quantity: Mapped[int] = mapped_column(Integer)
    unit_price: Mapped[float] = mapped_column(REAL)
    discount: Mapped[float] = mapped_column(REAL, server_default=text("0"))

    order: Mapped[Order] = relationship(back_populates="items")
    product: Mapped[Product] = relationship(back_populates="order_items")
