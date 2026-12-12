from __future__ import annotations

from datetime import date
from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Date,
    ForeignKey,
    ForeignKeyConstraint,
    Identity,
    Integer,
    MetaData,
    Numeric,
    String,
    Text,
    UniqueConstraint,
    create_engine,
    func,
    select,
    text,
)
from sqlalchemy.engine import URL
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column, relationship
from sqlalchemy.pool import NullPool

database_url = URL.create(
    "postgresql+psycopg",
    database="sql_learning",
    query={"host": "/var/run/postgresql", "port": "5433"},
)


class Base(DeclarativeBase):
    metadata = MetaData()


class Customer(Base):
    __tablename__ = "lesson02_customers"
    __table_args__ = (
        CheckConstraint(
            "btrim(full_name) <> ''",
            name="ck_lesson02_customers_name_nonblank",
        ),
        UniqueConstraint("email", name="uq_lesson02_customers_email"),
        {"prefixes": ["TEMPORARY"]},
    )

    customer_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=False),
        primary_key=True,
    )
    full_name: Mapped[str] = mapped_column(Text, nullable=False)
    email: Mapped[str] = mapped_column(String(254), nullable=False)
    gift_cards: Mapped[list[GiftCard]] = relationship(back_populates="customer")


class GiftCard(Base):
    __tablename__ = "lesson02_gift_cards"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_lesson02_gift_cards_balance_nonnegative",
        ),
        CheckConstraint(
            "btrim(code) <> ''",
            name="ck_lesson02_gift_cards_code_nonblank",
        ),
        UniqueConstraint("code", name="uq_lesson02_gift_cards_code"),
        {"prefixes": ["TEMPORARY"]},
    )

    card_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
    )
    customer_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey(
            "lesson02_customers.customer_id",
            ondelete="RESTRICT",
            onupdate="CASCADE",
            name="fk_lesson02_gift_cards_customer",
        ),
        nullable=False,
    )
    code: Mapped[str] = mapped_column(Text, nullable=False)
    balance: Mapped[Decimal] = mapped_column(
        Numeric(12, 2),
        nullable=False,
        server_default=text("0.00"),
    )
    issued_on: Mapped[date] = mapped_column(
        Date,
        nullable=False,
        server_default=text("CURRENT_DATE"),
    )
    customer: Mapped[Customer] = relationship(back_populates="gift_cards")


class Store(Base):
    __tablename__ = "lesson02_stores"
    __table_args__ = (
        CheckConstraint(
            "btrim(store_name) <> ''",
            name="ck_lesson02_stores_name_nonblank",
        ),
        UniqueConstraint("store_name", name="uq_lesson02_stores_name"),
        {"prefixes": ["TEMPORARY"]},
    )

    store_id: Mapped[int] = mapped_column(
        Integer,
        Identity(always=False),
        primary_key=True,
    )
    store_name: Mapped[str] = mapped_column(Text, nullable=False)


class StoreEvent(Base):
    __tablename__ = "lesson02_store_events"
    __table_args__ = (
        CheckConstraint(
            "btrim(event_name) <> ''",
            name="ck_lesson02_store_events_name_nonblank",
        ),
        {"prefixes": ["TEMPORARY"]},
    )

    event_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
    )
    store_id: Mapped[int] = mapped_column(
        Integer,
        ForeignKey(
            "lesson02_stores.store_id",
            ondelete="RESTRICT",
            name="fk_lesson02_store_events_store",
        ),
        nullable=False,
    )
    event_name: Mapped[str] = mapped_column(Text, nullable=False)
    event_date: Mapped[date] = mapped_column(
        Date,
        nullable=False,
        server_default=text("CURRENT_DATE"),
    )


class Offer(Base):
    __tablename__ = "lesson02_offers"
    __table_args__ = (
        UniqueConstraint("offer_name", name="uq_lesson02_offers_name"),
        {"prefixes": ["TEMPORARY"]},
    )

    offer_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=False),
        primary_key=True,
    )
    offer_name: Mapped[str] = mapped_column(Text, nullable=False)


class GiftCardOffer(Base):
    __tablename__ = "lesson02_gift_card_offers"
    __table_args__ = (
        ForeignKeyConstraint(
            ["card_id"],
            ["lesson02_gift_cards.card_id"],
            name="fk_lesson02_gift_card_offers_card",
            ondelete="CASCADE",
        ),
        ForeignKeyConstraint(
            ["offer_id"],
            ["lesson02_offers.offer_id"],
            name="fk_lesson02_gift_card_offers_offer",
            ondelete="RESTRICT",
        ),
        {"prefixes": ["TEMPORARY"]},
    )

    card_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    offer_id: Mapped[int] = mapped_column(BigInteger, primary_key=True)
    assigned_on: Mapped[date] = mapped_column(
        Date,
        nullable=False,
        server_default=text("CURRENT_DATE"),
    )


def expect_integrity_error(
    session: Session,
    label: str,
    instance: Base,
) -> None:
    try:
        with session.begin_nested():
            session.add(instance)
            session.flush()
    except IntegrityError as error:
        print(f"Ocekivano odbijeno ({label}): {error.orig}")


def main() -> None:
    engine = create_engine(
        database_url,
        pool_pre_ping=True,
        poolclass=NullPool,
    )

    try:
        with Session(engine) as session:
            database_name = session.scalar(select(func.current_database()))
            if database_name != "sql_learning":
                raise RuntimeError(
                    "DDL primer sme da koristi samo sql_learning bazu; "
                    f"aktivna baza je {database_name!r}."
                )

            print(f"Ciljna PostgreSQL baza: {database_name}")
            Base.metadata.create_all(session.connection())

            sam = Customer(full_name="Sam Taylor", email="sam@example.test")
            ava = Customer(full_name="Ava Chen", email="ava@example.test")
            store = Store(store_name="Austin Flagship")
            offer = Offer(offer_name="Summer promotion")
            session.add_all([sam, ava, store, offer])
            session.flush()

            first_card = GiftCard(
                customer=sam,
                code="BW-GC-0002",
                balance=Decimal("75.00"),
            )
            defaulted_card = GiftCard(
                customer=ava,
                code="BW-GC-0003",
            )
            event = StoreEvent(
                store_id=store.store_id,
                event_name="Summer sale",
            )
            session.add_all([first_card, defaulted_card, event])
            session.flush()

            membership = GiftCardOffer(
                card_id=first_card.card_id,
                offer_id=offer.offer_id,
            )
            session.add(membership)

            print("\nValidne kartice i serverski DEFAULT vrednosti:")
            rows = session.execute(
                select(
                    Customer.full_name,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.issued_on,
                )
                .join(GiftCard, GiftCard.customer_id == Customer.customer_id)
                .order_by(GiftCard.card_id)
            )
            for row in rows:
                print(row)

            expect_integrity_error(
                session,
                "FOREIGN KEY: nepostojeci customer_id",
                GiftCard(
                    customer_id=999999,
                    code="BW-GC-BAD-CUSTOMER",
                    balance=Decimal("10.00"),
                ),
            )
            expect_integrity_error(
                session,
                "CHECK: negativan saldo",
                GiftCard(
                    customer_id=sam.customer_id,
                    code="BW-GC-NEGATIVE",
                    balance=Decimal("-10.00"),
                ),
            )
            expect_integrity_error(
                session,
                "UNIQUE: ponovljen code",
                GiftCard(
                    customer_id=ava.customer_id,
                    code="BW-GC-0002",
                    balance=Decimal("20.00"),
                ),
            )
            expect_integrity_error(
                session,
                "CHECK: prazan naziv dogadjaja",
                StoreEvent(
                    store_id=store.store_id,
                    event_name="   ",
                ),
            )

            print("\nKreirane su samo privremene tabele ove sesije.")
            Base.metadata.drop_all(session.connection())
            session.commit()
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
