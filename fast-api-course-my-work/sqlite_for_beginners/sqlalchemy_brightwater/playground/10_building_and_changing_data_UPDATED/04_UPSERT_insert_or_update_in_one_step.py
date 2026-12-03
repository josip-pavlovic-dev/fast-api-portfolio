from sqlalchemy import (
    REAL,
    CheckConstraint,
    ForeignKey,
    Integer,
    Text,
    create_engine,
    event,
    select,
    text,
)
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.orm import (
    DeclarativeBase,
    Mapped,
    Session,
    mapped_column,
)


class PracticeBase(DeclarativeBase):
    pass


class PracticeCustomer(PracticeBase):
    __tablename__ = "customers"

    customer_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    first_name: Mapped[str] = mapped_column(Text, nullable=False)
    last_name: Mapped[str] = mapped_column(Text, nullable=False)


class GiftCard(PracticeBase):
    __tablename__ = "gift_cards"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_gift_cards_balance_nonnegative",
        ),
    )

    card_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    customer_id: Mapped[int] = mapped_column(
        ForeignKey("customers.customer_id"),
        nullable=False,
    )
    code: Mapped[str] = mapped_column(
        Text,
        unique=True,
        nullable=False,
    )
    balance: Mapped[float] = mapped_column(
        REAL,
        nullable=False,
        server_default=text("0"),
    )
    issued_on: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        server_default=text("(CURRENT_DATE)"),
    )


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")

    @event.listens_for(engine, "connect")
    def enable_foreign_keys(dbapi_connection, _connection_record) -> None:
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    with engine.connect() as connection:
        connection.exec_driver_sql("PRAGMA foreign_keys=ON")

    PracticeBase.metadata.create_all(engine)

    with Session(engine) as session:
        session.execute(
            sqlite_insert(PracticeCustomer).values(
                [
                    {
                        "customer_id": 12,
                        "first_name": "Abigail",
                        "last_name": "Hall",
                    },
                    {
                        "customer_id": 101,
                        "first_name": "Alex",
                        "last_name": "Morgan",
                    },
                ]
            )
        )

        session.execute(
            sqlite_insert(GiftCard).values(
                [
                    {
                        "customer_id": 12,
                        "code": "BW-GC-0002",
                        "balance": 40,
                    },
                    {
                        "customer_id": 101,
                        "code": "BW-GC-0004",
                        "balance": 0,
                    },
                ]
            )
        )
        session.commit()

        print("Početno stanje:")
        for gift_card in session.scalars(select(GiftCard).order_by(GiftCard.card_id)):
            print(
                gift_card.card_id,
                gift_card.code,
                gift_card.balance,
            )

        excluded = sqlite_insert(GiftCard).excluded

        top_up = (
            sqlite_insert(GiftCard)
            .values(
                customer_id=101,
                code="BW-GC-0004",
                balance=30,
            )
            .on_conflict_do_update(
                index_elements=[GiftCard.code],
                set_=dict(
                    balance=GiftCard.balance + excluded.balance,
                ),
            )
            .returning(GiftCard.code, GiftCard.balance)
        )
        print("DO UPDATE dopuna:", session.execute(top_up).one())
        session.commit()

        do_nothing = (
            sqlite_insert(GiftCard)
            .values(
                customer_id=101,
                code="BW-GC-0004",
                balance=30,
            )
            .on_conflict_do_nothing(
                index_elements=[GiftCard.code],
            )
            .returning(GiftCard.code, GiftCard.balance)
        )
        print("DO NOTHING RETURNING:", session.execute(do_nothing).all())
        session.commit()

        final_card_0004 = session.scalars(
            select(GiftCard).where(GiftCard.code == "BW-GC-0004")
        ).one()
        print(
            "Posle DO NOTHING:",
            final_card_0004.code,
            final_card_0004.balance,
        )

        set_exact = (
            sqlite_insert(GiftCard)
            .values(
                customer_id=12,
                code="BW-GC-0002",
                balance=40,
            )
            .on_conflict_do_update(
                index_elements=[GiftCard.code],
                set_=dict(
                    balance=excluded.balance,
                ),
            )
            .returning(GiftCard.code, GiftCard.balance)
        )
        print("Postavi tačno 40:", session.execute(set_exact).one())
        session.commit()

        insert_new_card = (
            sqlite_insert(GiftCard)
            .values(
                customer_id=12,
                code="BW-GC-NEW",
                balance=25,
            )
            .on_conflict_do_update(
                index_elements=[GiftCard.code],
                set_=dict(
                    balance=GiftCard.balance + excluded.balance,
                ),
            )
            .returning(
                GiftCard.card_id,
                GiftCard.code,
                GiftCard.balance,
            )
        )
        print("Novi kod:", session.execute(insert_new_card).one())
        session.commit()

        print("Konačno stanje:")
        for gift_card in session.scalars(select(GiftCard).order_by(GiftCard.card_id)):
            print(
                gift_card.card_id,
                gift_card.customer_id,
                gift_card.code,
                gift_card.balance,
                gift_card.issued_on,
            )

        with engine.connect() as connection:
            print(
                "Foreign key check:",
                connection.exec_driver_sql("PRAGMA foreign_key_check").all(),
            )

    engine.dispose()


if __name__ == "__main__":
    main()
