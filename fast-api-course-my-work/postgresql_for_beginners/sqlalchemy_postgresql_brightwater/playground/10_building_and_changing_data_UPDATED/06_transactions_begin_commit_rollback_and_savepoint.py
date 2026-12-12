from __future__ import annotations

from decimal import Decimal

from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    ForeignKey,
    Identity,
    MetaData,
    Numeric,
    String,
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
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import DeclarativeBase, Mapped, Session, mapped_column
from sqlalchemy.pool import NullPool

database_url = URL.create(
    "postgresql+psycopg",
    database="sql_learning",
    query={"host": "/var/run/postgresql", "port": "5433"},
)


class Base(DeclarativeBase):
    metadata = MetaData()


class Account(Base):
    __tablename__ = "lesson06_accounts"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_lesson06_accounts_balance",
        ),
        UniqueConstraint("account_code", name="uq_lesson06_accounts_code"),
        {"prefixes": ["TEMPORARY"]},
    )

    account_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=False),
        primary_key=True,
    )
    account_code: Mapped[str] = mapped_column(String(20), nullable=False)
    balance: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)


class Transfer(Base):
    __tablename__ = "lesson06_transfers"
    __table_args__ = (
        CheckConstraint(
            "amount > 0",
            name="ck_lesson06_transfers_amount",
        ),
        CheckConstraint(
            "source_account_id <> destination_account_id",
            name="ck_lesson06_transfers_distinct_accounts",
        ),
        {"prefixes": ["TEMPORARY"]},
    )

    transfer_id: Mapped[int] = mapped_column(
        BigInteger,
        Identity(always=True),
        primary_key=True,
    )
    source_account_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey(
            "lesson06_accounts.account_id",
            name="fk_lesson06_transfers_source",
        ),
        nullable=False,
    )
    destination_account_id: Mapped[int] = mapped_column(
        BigInteger,
        ForeignKey(
            "lesson06_accounts.account_id",
            name="fk_lesson06_transfers_destination",
        ),
        nullable=False,
    )
    amount: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)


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
                    insert(Account),
                    [
                        {
                            "account_code": "BW-AC-001",
                            "balance": Decimal("100.00"),
                        },
                        {
                            "account_code": "BW-AC-002",
                            "balance": Decimal("50.00"),
                        },
                    ],
                )

            with Session(bind=connection) as session:
                with session.begin():
                    source = session.scalar(
                        select(Account).where(Account.account_code == "BW-AC-001")
                    )
                    destination = session.scalar(
                        select(Account).where(Account.account_code == "BW-AC-002")
                    )
                    if source is None or destination is None:
                        raise RuntimeError("Probni racuni nisu kreirani.")

                    source.balance -= Decimal("20.00")
                    destination.balance += Decimal("20.00")
                    session.add(
                        Transfer(
                            source_account_id=source.account_id,
                            destination_account_id=destination.account_id,
                            amount=Decimal("20.00"),
                        )
                    )
                    session.flush()

                    # Flush the main transfer before rolling back only the optional bonus.
                    savepoint = session.begin_nested()
                    destination.balance += Decimal("5.00")
                    session.flush()
                    balance_with_bonus = session.scalar(
                        select(Account.balance).where(
                            Account.account_code == "BW-AC-002"
                        )
                    )
                    if balance_with_bonus != Decimal("75.00"):
                        raise RuntimeError("Savepoint bonus nije vidljiv.")
                    savepoint.rollback()

                    balance_without_bonus = session.scalar(
                        select(Account.balance).where(
                            Account.account_code == "BW-AC-002"
                        )
                    )
                    if balance_without_bonus != Decimal("70.00"):
                        raise RuntimeError("Rollback savepoint-a nije uspeo.")
                    print(
                        "Savepoint je ponistio opcioni bonus; glavni transfer "
                        f"ostaje u transakciji: {balance_without_bonus}"
                    )

                with session.begin():
                    balances = session.execute(
                        select(Account.account_code, Account.balance).order_by(
                            Account.account_code
                        )
                    ).all()
                    transfer_count = session.scalar(
                        select(func.count()).select_from(Transfer)
                    )
                    if [row.balance for row in balances] != [
                        Decimal("80.00"),
                        Decimal("70.00"),
                    ]:
                        raise RuntimeError("COMMIT nije sacuvao ocekivane salde.")
                    if transfer_count != 1:
                        raise RuntimeError("COMMIT nije sacuvao evidenciju prenosa.")
                    print("\nPosle COMMIT-a:", [tuple(row) for row in balances])
                    print("Evidencija prenosa:", transfer_count)

                with session.begin():
                    try:
                        with session.begin_nested():
                            session.execute(
                                update(Account)
                                .where(Account.account_code == "BW-AC-002")
                                .values(balance=Decimal("-1.00"))
                            )
                    except IntegrityError as error:
                        if getattr(error.orig, "sqlstate", None) != "23514":
                            raise
                        print(
                            "\nOcekivani CHECK violation je ponisten "
                            "savepoint-om; spoljna transakcija je aktivna."
                        )

                    recovered_balance = session.scalar(
                        select(Account.balance).where(
                            Account.account_code == "BW-AC-002"
                        )
                    )
                    if recovered_balance != Decimal("70.00"):
                        raise RuntimeError("Sesija nije nastavila sa ispravnim saldom.")

                rollback_transaction = session.begin()
                source = session.scalar(
                    select(Account).where(Account.account_code == "BW-AC-001")
                )
                destination = session.scalar(
                    select(Account).where(Account.account_code == "BW-AC-002")
                )
                if source is None or destination is None:
                    raise RuntimeError("Racuni nedostaju pre rollback testa.")

                source.balance -= Decimal("10.00")
                destination.balance += Decimal("10.00")
                session.add(
                    Transfer(
                        source_account_id=source.account_id,
                        destination_account_id=destination.account_id,
                        amount=Decimal("10.00"),
                    )
                )
                session.flush()
                balances_before_rollback = session.execute(
                    select(Account.account_code, Account.balance).order_by(
                        Account.account_code
                    )
                ).all()
                print(
                    "\nNepotvrđeno stanje pre celog ROLLBACK-a:",
                    [tuple(row) for row in balances_before_rollback],
                )
                rollback_transaction.rollback()

                balances_after_rollback = session.execute(
                    select(Account.account_code, Account.balance).order_by(
                        Account.account_code
                    )
                ).all()
                transfer_count_after_rollback = session.scalar(
                    select(func.count()).select_from(Transfer)
                )
                if [row.balance for row in balances_after_rollback] != [
                    Decimal("80.00"),
                    Decimal("70.00"),
                ]:
                    raise RuntimeError("ROLLBACK nije vratio prethodne salde.")
                if transfer_count_after_rollback != 1:
                    raise RuntimeError("ROLLBACK nije ponistio drugi prenos.")
                print(
                    "Posle celog ROLLBACK-a:",
                    [tuple(row) for row in balances_after_rollback],
                )
                session.rollback()

                delete_transaction = session.begin()
                session.execute(delete(Transfer))
                session.execute(delete(Account))
                counts_inside_delete = (
                    session.scalar(select(func.count()).select_from(Account)),
                    session.scalar(select(func.count()).select_from(Transfer)),
                )
                if counts_inside_delete != (0, 0):
                    raise RuntimeError("Probno brisanje nije ispraznilo tabele.")
                delete_transaction.rollback()

                restored_counts = (
                    session.scalar(select(func.count()).select_from(Account)),
                    session.scalar(select(func.count()).select_from(Transfer)),
                )
                if restored_counts != (2, 1):
                    raise RuntimeError("Rollback DELETE-a nije vratio redove.")
                print("\nRedovi posle DELETE i ROLLBACK:", restored_counts)
                session.rollback()

                with session.begin():
                    final_state = session.execute(
                        select(Account.account_code, Account.balance).order_by(
                            Account.account_code
                        )
                    ).all()
                    print("\nKonacno stanje:")
                    for row in final_state:
                        print(tuple(row))

            with connection.begin():
                connection.exec_driver_sql("DROP TABLE lesson06_transfers")
                connection.exec_driver_sql("DROP TABLE lesson06_accounts")
            print("\nPrivremene tabele su uklonjene.")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
