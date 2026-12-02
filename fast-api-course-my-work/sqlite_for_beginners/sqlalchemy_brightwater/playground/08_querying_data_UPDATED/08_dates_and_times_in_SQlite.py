from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Order


def main() -> None:
    march = (
        select(func.count())
        .select_from(Order)
        .where(
            Order.order_date >= "2026-03-01",
            Order.order_date < "2026-04-01",
        )
    )
    saturdays = (
        select(func.count())
        .select_from(Order)
        .where(func.strftime("%w", Order.order_date) == "6")
    )

    with SessionLocal() as session:
        print("Mart 2026:", session.scalar(march))
        print("Sve subote:", session.scalar(saturdays))

    days_to_ship = func.julianday(Order.shipped_date) - func.julianday(Order.order_date)
    shipping_query = (
        select(
            func.count().label("sa_datumom_slanja"),
            func.count(days_to_ship).label("izracunatih_razlika"),
            func.round(func.avg(days_to_ship), 1).label("prosecno_dana"),
        )
        .select_from(Order)
        .where(Order.channel == "Online", Order.shipped_date.is_not(None))
    )

    with SessionLocal() as session:
        print(session.execute(shipping_query).one())


if __name__ == "__main__":
    main()
