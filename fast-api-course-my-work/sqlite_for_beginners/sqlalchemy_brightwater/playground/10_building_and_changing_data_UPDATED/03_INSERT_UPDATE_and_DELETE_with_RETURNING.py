from sqlalchemy import (
    REAL,
    CheckConstraint,
    ForeignKey,
    Integer,
    Text,
    create_engine,
    delete,
    event,
    insert,
    select,
    text,
    update,
)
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
        server_default=text("0"),
        nullable=False,
    )
    issued_on: Mapped[str] = mapped_column(
        Text,
        server_default=text("(CURRENT_DATE)"),
        nullable=False,
    )


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")

    @event.listens_for(engine, "connect")
    def enable_foreign_keys(dbapi_connection, _connection_record) -> None:
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    PracticeBase.metadata.create_all(engine)

    with Session(engine) as session:
        session.execute(
            insert(PracticeCustomer).values(
                [
                    {
                        "customer_id": 12,
                        "first_name": "Abigail",
                        "last_name": "Hall",
                    },
                    {
                        "customer_id": 48,
                        "first_name": "Zoe",
                        "last_name": "Taylor",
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
            insert(GiftCard).values(
                [
                    {
                        "customer_id": 12,
                        "code": "BW-GC-0002",
                        "balance": 75,
                    },
                    {
                        "customer_id": 48,
                        "code": "BW-GC-0003",
                        "balance": 25,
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
                gift_card.issued_on,
            )

        insert_new_card = (
            insert(GiftCard)
            .values(
                customer_id=101,
                code="BW-GC-0004",
                balance=100,
            )
            .returning(
                GiftCard.card_id,
                GiftCard.code,
                GiftCard.issued_on,
            )
        )
        new_card = session.execute(insert_new_card).one()
        print("INSERT RETURNING:", tuple(new_card))
        session.commit()

        preview = session.scalars(
            select(GiftCard).where(GiftCard.code == "BW-GC-0002")
        ).one_or_none()
        if preview is None:
            raise LookupError("Kartica BW-GC-0002 nije pronađena")
        print("Pre UPDATE:", preview.code, preview.balance)

        update_card = (
            update(GiftCard)
            .where(GiftCard.code == "BW-GC-0002")
            .values(balance=GiftCard.balance - 20)
            .returning(GiftCard.code, GiftCard.balance)
        )
        updated_card = session.execute(update_card).all()
        print("UPDATE RETURNING:", updated_card)
        session.commit()

        dangerous_update = (
            update(GiftCard)
            .values(balance=0)
            .returning(GiftCard.code, GiftCard.balance)
        )
        dangerous_rows = session.execute(dangerous_update).all()
        print("Opasan UPDATE u otvorenoj transakciji:", dangerous_rows)
        session.rollback()

        print("Posle rollback-a:")
        for gift_card in session.scalars(select(GiftCard).order_by(GiftCard.card_id)):
            print(
                gift_card.card_id,
                gift_card.code,
                gift_card.balance,
            )

        delete_card = (
            delete(GiftCard)
            .where(GiftCard.code == "BW-GC-0003")
            .returning(
                GiftCard.card_id,
                GiftCard.code,
                GiftCard.balance,
            )
        )
        deleted_card = session.execute(delete_card).all()
        print("DELETE RETURNING:", deleted_card)
        session.commit()

        insert_two_cards = (
            insert(GiftCard)
            .values(
                [
                    {
                        "customer_id": 12,
                        "code": "BW-GC-0005",
                        "balance": 20,
                    },
                    {
                        "customer_id": 48,
                        "code": "BW-GC-0006",
                        "balance": 40,
                    },
                ]
            )
            .returning(GiftCard.card_id, GiftCard.code)
        )
        two_cards = session.execute(insert_two_cards).all()
        print("Višeredni INSERT RETURNING:", two_cards)
        session.commit()

        print("Konačno stanje:")
        for gift_card in session.scalars(select(GiftCard).order_by(GiftCard.card_id)):
            print(
                gift_card.card_id,
                gift_card.code,
                gift_card.balance,
                gift_card.issued_on,
            )

    engine.dispose()


if __name__ == "__main__":
    main()
