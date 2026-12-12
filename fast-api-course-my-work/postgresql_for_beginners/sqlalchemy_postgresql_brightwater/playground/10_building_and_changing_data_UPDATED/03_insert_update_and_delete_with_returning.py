from __future__ import annotations

from datetime import date
from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    Date,
    ForeignKey,
    Identity,
    MetaData,
    Numeric,
    String,
    Text,
    UniqueConstraint,
    create_engine,
    delete,
    func,
    insert,
    select,
    text,
    update,
)
from sqlalchemy.engine import URL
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
    __tablename__ = "lesson03_customers"
    __table_args__ = (
        CheckConstraint(
            "btrim(full_name) <> ''",
            name="ck_lesson03_customers_name_nonblank",
        ),
        UniqueConstraint("email", name="uq_lesson03_customers_email"),
        {"prefixes": ["TEMPORARY"]},
    )

    customer_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=False),
        primary_key=True,
    )
    full_name: Mapped[str] = mapped_column(Text, nullable=False)
    email: Mapped[str] = mapped_column(String(254), nullable=False)


class GiftCard(Base):
    __tablename__ = "lesson03_gift_cards"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_lesson03_gift_cards_balance_nonnegative",
        ),
        CheckConstraint(
            "btrim(code) <> ''",
            name="ck_lesson03_gift_cards_code_nonblank",
        ),
        UniqueConstraint("code", name="uq_lesson03_gift_cards_code"),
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
            "lesson03_customers.customer_id",
            ondelete="RESTRICT",
            name="fk_lesson03_gift_cards_customer",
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


def main() -> None:
    engine = create_engine(
        database_url,
        pool_pre_ping=True,
        poolclass=NullPool,
    )

    try:
        with Session(engine) as session:
            database_name = session.scalar(select(func.current_database()))
            port = session.scalar(select(func.current_setting("port")))
            if database_name != "sql_learning" or port != "5433":
                raise RuntimeError(
                    "DML primer sme da koristi samo sql_learning na portu 5433; "
                    f"aktivna baza je {database_name!r}, port je {port!r}."
                )

            print(f"Ciljna PostgreSQL baza: {database_name}, port: {port}")
            Base.metadata.create_all(session.connection())

            customer_rows = (
                session.execute(
                    insert(Customer)
                    .values(
                        [
                            {
                                "full_name": "Sam Taylor",
                                "email": "sam@example.test",
                            },
                            {
                                "full_name": "Zoe Taylor",
                                "email": "zoe@example.test",
                            },
                            {
                                "full_name": "Alex Morgan",
                                "email": "alex@example.test",
                            },
                        ]
                    )
                    .returning(Customer.customer_id, Customer.email)
                )
                .mappings()
                .all()
            )
            customer_id_by_email: dict[str, int] = {
                str(row["email"]): int(row["customer_id"]) for row in customer_rows
            }
            expected_emails = {
                "sam@example.test",
                "zoe@example.test",
                "alex@example.test",
            }
            if set(customer_id_by_email) != expected_emails:
                raise RuntimeError("Nisu vraceni svi ocekivani kupci.")

            initial_cards = session.execute(
                insert(GiftCard)
                .values(
                    [
                        {
                            "customer_id": customer_id_by_email["sam@example.test"],
                            "code": "BW-GC-0002",
                            "balance": Decimal("75.00"),
                        },
                        {
                            "customer_id": customer_id_by_email["zoe@example.test"],
                            "code": "BW-GC-0003",
                            "balance": Decimal("25.00"),
                        },
                    ]
                )
                .returning(
                    GiftCard.card_id,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.issued_on,
                )
            ).all()
            print("\nPocetne kartice:")
            for initial_card in initial_cards:
                print(tuple(initial_card))

            new_card = session.execute(
                insert(GiftCard)
                .values(
                    customer_id=customer_id_by_email["alex@example.test"],
                    code="BW-GC-0004",
                    balance=Decimal("100.00"),
                )
                .returning(
                    GiftCard.card_id,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.issued_on,
                )
            ).one()
            print("\nINSERT RETURNING:", tuple(new_card))

            two_cards = session.execute(
                insert(GiftCard)
                .values(
                    [
                        {
                            "customer_id": customer_id_by_email["sam@example.test"],
                            "code": "BW-GC-0005",
                            "balance": Decimal("20.00"),
                        },
                        {
                            "customer_id": customer_id_by_email["zoe@example.test"],
                            "code": "BW-GC-0006",
                            "balance": Decimal("40.00"),
                        },
                    ]
                )
                .returning(GiftCard.card_id, GiftCard.code, GiftCard.balance)
            ).all()
            print("\nVise-redni INSERT RETURNING:")
            for inserted_card in two_cards:
                print(tuple(inserted_card))

            before_update = session.execute(
                select(GiftCard.code, GiftCard.balance).where(
                    GiftCard.code == "BW-GC-0002"
                )
            ).one_or_none()
            if before_update is None:
                raise LookupError("Kartica BW-GC-0002 nije pronadjena.")
            print("\nPre UPDATE:", tuple(before_update))

            updated_card = session.execute(
                update(GiftCard)
                .where(GiftCard.code == "BW-GC-0002")
                .values(balance=GiftCard.balance - Decimal("20.00"))
                .returning(GiftCard.code, GiftCard.balance)
            ).all()
            if len(updated_card) != 1:
                raise RuntimeError("UPDATE nije promenio tacno jednu karticu.")
            print("UPDATE RETURNING (nova vrednost):", updated_card)

            savepoint = session.begin_nested()
            dangerous_rows = session.execute(
                update(GiftCard)
                .values(balance=Decimal("0.00"))
                .returning(GiftCard.code, GiftCard.balance)
            ).all()
            print("\nNamerni UPDATE bez WHERE unutar savepoint-a:")
            for dangerous_row in dangerous_rows:
                print(tuple(dangerous_row))
            savepoint.rollback()

            after_rollback = session.execute(
                select(GiftCard.code, GiftCard.balance).order_by(GiftCard.card_id)
            ).all()
            print("\nStanje posle rollback-a savepoint-a:")
            for rolled_back_card in after_rollback:
                print(tuple(rolled_back_card))

            deleted_card = session.execute(
                delete(GiftCard)
                .where(GiftCard.code == "BW-GC-0003")
                .returning(
                    GiftCard.card_id,
                    GiftCard.code,
                    GiftCard.balance,
                )
            ).all()
            if len(deleted_card) != 1:
                raise RuntimeError("DELETE nije uklonio tacno jednu karticu.")
            print("\nDELETE RETURNING:", deleted_card)

            final_cards = session.execute(
                select(
                    GiftCard.card_id,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.issued_on,
                ).order_by(GiftCard.card_id)
            ).all()
            print("\nKonacno stanje:")
            for final_card in final_cards:
                print(tuple(final_card))

            Base.metadata.drop_all(session.connection())
            session.commit()
            print("\nPrivremene tabele su uklonjene.")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
