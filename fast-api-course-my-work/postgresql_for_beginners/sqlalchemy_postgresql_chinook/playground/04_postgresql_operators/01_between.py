from decimal import Decimal

from sqlalchemy import select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice


def main() -> None:
    ordinary_range = (
        select(Invoice.invoice_id, Invoice.total)
        .where(Invoice.total.between(Decimal("5.00"), Decimal("10.00")))
        .order_by(Invoice.total, Invoice.invoice_id)
        .limit(10)
    )
    reversed_range = (
        select(Invoice.invoice_id, Invoice.total)
        .where(Invoice.total.between(Decimal("10.00"), Decimal("5.00")))
        .order_by(Invoice.total, Invoice.invoice_id)
        .limit(10)
    )
    symmetric_range = (
        select(Invoice.invoice_id, Invoice.total)
        .where(
            Invoice.total.between(
                Decimal("10.00"),
                Decimal("5.00"),
                symmetric=True,
            )
        )
        .order_by(Invoice.total, Invoice.invoice_id)
        .limit(10)
    )

    with SessionLocal() as session:
        print("BETWEEN 5.00 AND 10.00:", session.execute(ordinary_range).all())
        print("Obrnuti BETWEEN:", session.execute(reversed_range).all())
        print("Obrnuti BETWEEN SYMMETRIC:", session.execute(symmetric_range).all())


if __name__ == "__main__":
    main()
