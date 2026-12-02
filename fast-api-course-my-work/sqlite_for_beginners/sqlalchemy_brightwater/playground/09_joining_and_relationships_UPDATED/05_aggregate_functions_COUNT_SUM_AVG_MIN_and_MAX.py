from sqlalchemy import func, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import OrderItem


def main() -> None:
    statement = select(
        func.count().label("order_lines"),
        func.sum(OrderItem.quantity).label("units"),
        func.round(
            func.sum(
                OrderItem.quantity * OrderItem.unit_price * (1 - OrderItem.discount)
            ),
            2,
        ).label("sales"),
        func.round(func.avg(OrderItem.unit_price), 2).label("average_line_price"),
        func.min(OrderItem.unit_price).label("minimum_line_price"),
        func.max(OrderItem.unit_price).label("maximum_line_price"),
    )

    with SessionLocal() as session:
        summary = session.execute(statement).one()
        print(summary)


if __name__ == "__main__":
    main()
