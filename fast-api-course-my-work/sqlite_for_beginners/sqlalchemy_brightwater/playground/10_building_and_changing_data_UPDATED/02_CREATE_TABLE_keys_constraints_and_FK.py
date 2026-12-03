from sqlalchemy import (
    REAL,
    CheckConstraint,
    ForeignKey,
    Integer,
    Text,
    create_engine,
    event,
    inspect,
    select,
    text,
)
from sqlalchemy.exc import IntegrityError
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


class PracticeStore(PracticeBase):
    __tablename__ = "stores"

    store_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    store_name: Mapped[str] = mapped_column(Text, nullable=False)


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


class StoreEvent(PracticeBase):
    __tablename__ = "store_events"
    __table_args__ = (
        CheckConstraint(
            "length(trim(event_name)) > 0",
            name="ck_store_events_event_name_not_empty",
        ),
    )

    event_id: Mapped[int] = mapped_column(Integer, primary_key=True)
    store_id: Mapped[int] = mapped_column(
        ForeignKey("stores.store_id"),
        nullable=False,
    )
    event_name: Mapped[str] = mapped_column(Text, nullable=False)
    event_date: Mapped[str] = mapped_column(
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

    with engine.connect() as connection:
        foreign_keys = connection.exec_driver_sql("PRAGMA foreign_keys").scalar_one()
        print("PRAGMA foreign_keys:", foreign_keys)

    with Session(engine) as session:
        session.add_all(
            [
                PracticeCustomer(
                    customer_id=12,
                    first_name="Abigail",
                    last_name="Hall",
                ),
                PracticeCustomer(
                    customer_id=48,
                    first_name="Zoe",
                    last_name="Taylor",
                ),
                PracticeStore(
                    store_id=1,
                    store_name="Austin Flagship",
                ),
            ]
        )
        session.commit()

        try:
            session.add(
                GiftCard(
                    customer_id=9999,
                    code="BW-GC-0001",
                    balance=50,
                )
            )
            session.commit()
        except IntegrityError as exc:
            session.rollback()
            print("Odbijen nepostojeći kupac:", exc.orig)

        try:
            session.add(
                GiftCard(
                    customer_id=12,
                    code="BW-GC-0002",
                    balance=-10,
                )
            )
            session.commit()
        except IntegrityError as exc:
            session.rollback()
            print("Odbijen negativan saldo:", exc.orig)

        try:
            session.add_all(
                [
                    GiftCard(
                        customer_id=12,
                        code="BW-GC-0002",
                        balance=75,
                    ),
                    GiftCard(
                        customer_id=48,
                        code="BW-GC-0003",
                        balance=25,
                    ),
                ]
            )
            session.commit()

            session.add(
                GiftCard(
                    customer_id=12,
                    code="BW-GC-0004",
                )
            )
            session.commit()
        except IntegrityError as exc:
            session.rollback()
            print("Odbijen upis poklon-kartice:", exc.orig)

        gift_cards = session.scalars(select(GiftCard).order_by(GiftCard.card_id)).all()
        print("Poklon-kartice:")
        for gift_card in gift_cards:
            print(
                gift_card.card_id,
                gift_card.customer_id,
                gift_card.code,
                gift_card.balance,
                gift_card.issued_on,
            )

        try:
            session.add(
                GiftCard(
                    customer_id=48,
                    code="BW-GC-0002",
                    balance=10,
                )
            )
            session.commit()
        except IntegrityError as exc:
            session.rollback()
            print("Odbijena duplikat šifra:", exc.orig)

        try:
            session.add(
                StoreEvent(
                    store_id=1,
                    event_name="Summer sale",
                )
            )
            session.commit()

            session.add(
                StoreEvent(
                    store_id=99,
                    event_name="Grand opening",
                )
            )
            session.commit()
        except IntegrityError as exc:
            session.rollback()
            print("Odbijen nepostojeći store_id:", exc.orig)

        try:
            session.add(
                StoreEvent(
                    store_id=1,
                    event_name="   ",
                )
            )
            session.commit()
        except IntegrityError as exc:
            session.rollback()
            print("Odbijen prazan naziv događaja:", exc.orig)

        store_events = session.scalars(
            select(StoreEvent).order_by(StoreEvent.event_id)
        ).all()
        print("Događaji:")
        for store_event in store_events:
            print(
                store_event.event_id,
                store_event.store_id,
                store_event.event_name,
                store_event.event_date,
            )

    inspector = inspect(engine)
    print("Gift cards foreign keys:")
    print(inspector.get_foreign_keys("gift_cards"))
    print("Store events check constraints:")
    print(inspector.get_check_constraints("store_events"))

    with engine.connect() as connection:
        print(
            "Foreign key check:",
            connection.exec_driver_sql("PRAGMA foreign_key_check").all(),
        )

    engine.dispose()


if __name__ == "__main__":
    main()
