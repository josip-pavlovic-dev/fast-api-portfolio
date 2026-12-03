from sqlalchemy import REAL, CheckConstraint, Text, create_engine, delete, select
from sqlalchemy.orm import (
    DeclarativeBase,
    Mapped,
    Session,
    mapped_column,
)


class PracticeBase(DeclarativeBase):
    pass


class GiftCard(PracticeBase):
    __tablename__ = "gift_cards"
    __table_args__ = (
        CheckConstraint(
            "balance >= 0",
            name="ck_gift_cards_balance_nonnegative",
        ),
    )

    card_id: Mapped[int] = mapped_column(primary_key=True)
    code: Mapped[str] = mapped_column(Text, unique=True, nullable=False)
    balance: Mapped[float] = mapped_column(REAL, nullable=False)
    status: Mapped[str] = mapped_column(
        Text,
        nullable=False,
        default="Active",
    )


def main() -> None:
    engine = create_engine("sqlite+pysqlite:///:memory:")
    PracticeBase.metadata.create_all(engine)

    with Session(engine) as session:
        session.add_all(
            [
                GiftCard(code="BW-GC-0002", balance=40, status="Active"),
                GiftCard(code="BW-GC-0004", balance=100, status="Active"),
            ]
        )
        session.commit()

        try:
            with session.begin():
                card_0002 = session.scalars(
                    select(GiftCard).where(GiftCard.code == "BW-GC-0002")
                ).one()
                card_0002.status = "Frozen"
                print("Pre ROLLBACK:", card_0002.status)
                raise RuntimeError("Nameran rollback transakcije")
        except RuntimeError as exc:
            print("Rukovanje izuzetkom:", exc)

        session.expire_all()
        card_0002 = session.scalars(
            select(GiftCard).where(GiftCard.code == "BW-GC-0002")
        ).one()
        print("Posle ROLLBACK:", card_0002.status)
        session.rollback()

        with session.begin():
            card_0002 = session.scalars(
                select(GiftCard).where(GiftCard.code == "BW-GC-0002")
            ).one()
            card_0002.status = "Frozen"

        session.expire_all()
        card_0002 = session.scalars(
            select(GiftCard).where(GiftCard.code == "BW-GC-0002")
        ).one()
        print("Posle COMMIT:", card_0002.status)
        session.rollback()

        with session.begin():
            card_0002 = session.scalars(
                select(GiftCard).where(GiftCard.code == "BW-GC-0002")
            ).one()
            card_0002.balance += 25

            nested = session.begin_nested()
            card_0004 = session.scalars(
                select(GiftCard).where(GiftCard.code == "BW-GC-0004")
            ).one()
            card_0004.balance += 500

            print(
                "Pre savepoint rollback:",
                card_0002.balance,
                card_0004.balance,
            )
            nested.rollback()

            print(
                "Posle savepoint rollback:",
                card_0002.balance,
                card_0004.balance,
            )

        print("Posle COMMIT savepoint primera:")
        for gift_card in session.scalars(select(GiftCard).order_by(GiftCard.card_id)):
            print(
                gift_card.code,
                gift_card.balance,
                gift_card.status,
            )
        session.rollback()

        transaction = session.begin()
        session.execute(delete(GiftCard))
        print(
            "Telo DELETE transakcije pre rollback:",
            session.scalars(select(GiftCard)).all(),
        )
        transaction.rollback()

        print(
            "Posle DELETE transakcije i rollback:",
            session.scalars(select(GiftCard)).all(),
        )

    engine.dispose()


if __name__ == "__main__":
    main()
