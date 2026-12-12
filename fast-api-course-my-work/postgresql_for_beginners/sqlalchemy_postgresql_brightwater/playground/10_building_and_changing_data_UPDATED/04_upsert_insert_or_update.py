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
    func,
    insert,
    select,
    text,
)
from sqlalchemy.dialects.postgresql import insert as pg_insert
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
    __tablename__ = "lesson04_customers"
    __table_args__ = (
        CheckConstraint(
            "btrim(full_name) <> ''",
            name="ck_lesson04_customers_name_nonblank",
        ),
        UniqueConstraint("email", name="uq_lesson04_customers_email"),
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
    __tablename__ = "lesson04_gift_cards"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_lesson04_gift_cards_balance_nonnegative",
        ),
        CheckConstraint(
            "status IN ('active', 'suspended')",
            name="ck_lesson04_gift_cards_status",
        ),
        CheckConstraint(
            "btrim(code) <> ''",
            name="ck_lesson04_gift_cards_code_nonblank",
        ),
        UniqueConstraint("code", name="uq_lesson04_gift_cards_code"),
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
            "lesson04_customers.customer_id",
            ondelete="RESTRICT",
            name="fk_lesson04_gift_cards_customer",
        ),
        nullable=False,
    )
    code: Mapped[str] = mapped_column(Text, nullable=False)
    balance: Mapped[Decimal] = mapped_column(
        Numeric(12, 2),
        nullable=False,
        server_default=text("0.00"),
    )
    status: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("'active'"),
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
            server_version_number = session.scalar(
                select(func.current_setting("server_version_num"))
            )
            if (
                database_name != "sql_learning"
                or port != "5433"
                or server_version_number is None
                or int(server_version_number) < 190000
            ):
                raise RuntimeError(
                    "Primer ocekuje PostgreSQL 19+ u sql_learning na portu 5433; "
                    f"baza={database_name!r}, port={port!r}, "
                    f"server_version_num={server_version_number!r}."
                )

            print(
                "Ciljna PostgreSQL baza: "
                f"{database_name}, port: {port}, verzija: {server_version_number}"
            )
            Base.metadata.create_all(session.connection())

            customer_rows = (
                session.execute(
                    insert(Customer)
                    .values(
                        [
                            {
                                "full_name": "Abigail Hall",
                                "email": "abigail@example.test",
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
                str(customer_row["email"]): int(customer_row["customer_id"])
                for customer_row in customer_rows
            }
            expected_emails = {
                "abigail@example.test",
                "alex@example.test",
            }
            if set(customer_id_by_email) != expected_emails:
                raise RuntimeError("Nisu vraceni svi ocekivani kupci.")

            initial_cards = session.execute(
                insert(GiftCard)
                .values(
                    [
                        {
                            "customer_id": customer_id_by_email["abigail@example.test"],
                            "code": "BW-GC-0002",
                            "balance": Decimal("40.00"),
                            "issued_on": date(2025, 11, 1),
                        },
                        {
                            "customer_id": customer_id_by_email["alex@example.test"],
                            "code": "BW-GC-0004",
                            "balance": Decimal("0.00"),
                            "issued_on": date(2025, 11, 3),
                        },
                    ]
                )
                .returning(
                    GiftCard.card_id,
                    GiftCard.customer_id,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.status,
                    GiftCard.issued_on,
                )
            ).all()
            print("\nPocetne kartice:")
            for initial_card in initial_cards:
                print(tuple(initial_card))

            top_up_insert = pg_insert(GiftCard).values(
                customer_id=customer_id_by_email["alex@example.test"],
                code="BW-GC-0004",
                balance=Decimal("30.00"),
            )
            top_up_statement = top_up_insert.on_conflict_do_update(
                index_elements=[GiftCard.code],
                set_={
                    "balance": GiftCard.balance + top_up_insert.excluded.balance,
                },
            ).returning(
                GiftCard.card_id,
                GiftCard.code,
                GiftCard.balance,
                GiftCard.status,
                GiftCard.issued_on,
            )
            topped_up_card = session.execute(top_up_statement).one()
            if topped_up_card.balance != Decimal("30.00"):
                raise RuntimeError("DO UPDATE nije dodao ocekivanu dopunu.")
            print("\nDO UPDATE dopuna:", tuple(topped_up_card))

            do_nothing_insert = pg_insert(GiftCard).values(
                customer_id=customer_id_by_email["abigail@example.test"],
                code="BW-GC-0004",
                balance=Decimal("30.00"),
            )
            do_nothing_statement = do_nothing_insert.on_conflict_do_nothing(
                index_elements=[GiftCard.code],
            ).returning(GiftCard.card_id, GiftCard.code, GiftCard.balance)
            skipped_rows = session.execute(do_nothing_statement).all()
            if skipped_rows:
                raise RuntimeError("DO NOTHING je neocekivano vratio konfliktni red.")
            print("\nDO NOTHING RETURNING:", skipped_rows)

            stored_card = session.execute(
                select(
                    Customer.full_name,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.status,
                    GiftCard.issued_on,
                )
                .join(Customer, Customer.customer_id == GiftCard.customer_id)
                .where(GiftCard.code == "BW-GC-0004")
            ).one()
            if (
                stored_card.full_name != "Alex Morgan"
                or stored_card.balance != Decimal("30.00")
            ):
                raise RuntimeError("DO NOTHING je promenio postojeci red.")
            print("Postojeci red posle DO NOTHING:", tuple(stored_card))

            selected_or_inserted = session.execute(
                text("""
                    INSERT INTO lesson04_gift_cards (customer_id, code, balance)
                    VALUES (:customer_id, :code, :balance)
                    ON CONFLICT (code) DO SELECT
                    RETURNING
                        OLD.card_id AS old_card_id,
                        NEW.card_id AS returned_card_id,
                        NEW.customer_id AS returned_customer_id,
                        NEW.code AS code,
                        NEW.balance AS balance,
                        NEW.status AS status,
                        NEW.issued_on AS issued_on
                """),
                {
                    "customer_id": customer_id_by_email["abigail@example.test"],
                    "code": "BW-GC-0004",
                    "balance": Decimal("99.00"),
                },
            ).one()
            if (
                selected_or_inserted.balance != Decimal("30.00")
                or selected_or_inserted.returned_customer_id
                != customer_id_by_email["alex@example.test"]
            ):
                raise RuntimeError("DO SELECT nije vratio sacuvani konfliktni red.")
            print("\nPostgreSQL 19 DO SELECT:", tuple(selected_or_inserted))

            exact_insert = pg_insert(GiftCard).values(
                customer_id=customer_id_by_email["abigail@example.test"],
                code="BW-GC-0002",
                balance=Decimal("40.00"),
            )
            exact_statement = exact_insert.on_conflict_do_update(
                index_elements=[GiftCard.code],
                set_={"balance": exact_insert.excluded.balance},
            ).returning(
                GiftCard.code,
                GiftCard.balance,
                GiftCard.status,
                GiftCard.issued_on,
            )
            exact_card = session.execute(exact_statement).one()
            if exact_card.balance != Decimal("40.00"):
                raise RuntimeError("UPSERT nije postavio tacan saldo.")
            print("\nPostavi saldo na tacnu vrednost:", tuple(exact_card))

            new_card_insert = pg_insert(GiftCard).values(
                customer_id=customer_id_by_email["abigail@example.test"],
                code="BW-GC-NEW",
                balance=Decimal("25.00"),
            )
            new_card_statement = new_card_insert.on_conflict_do_update(
                index_elements=[GiftCard.code],
                set_={
                    "balance": GiftCard.balance + new_card_insert.excluded.balance,
                },
            ).returning(
                GiftCard.card_id,
                GiftCard.code,
                GiftCard.balance,
                GiftCard.status,
                GiftCard.issued_on,
            )
            new_card = session.execute(new_card_statement).one()
            if new_card.balance != Decimal("25.00"):
                raise RuntimeError("Novi kod nije umetnut sa ocekivanim saldom.")
            print("\nNovi kod kroz UPSERT:", tuple(new_card))

            final_cards = session.execute(
                select(
                    Customer.full_name,
                    GiftCard.code,
                    GiftCard.balance,
                    GiftCard.status,
                    GiftCard.issued_on,
                )
                .join(Customer, Customer.customer_id == GiftCard.customer_id)
                .order_by(GiftCard.card_id)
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
