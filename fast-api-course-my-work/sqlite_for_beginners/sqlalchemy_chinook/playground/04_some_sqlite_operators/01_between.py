from decimal import Decimal

from sqlalchemy import literal, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Invoice


def main() -> None:
    invoices_in_range = (
        select(Invoice.invoice_id, Invoice.billing_address, Invoice.total)
        .where(Invoice.total.between(Decimal("5.00"), Decimal("10.00")))
        .order_by(Invoice.total, Invoice.invoice_id)
        .limit(5)
    )
    boundaries = select(
        literal(5).between(5, 10),
        literal(10).between(5, 10),
        literal(1).between(literal(None), 0),
        literal(1).between(literal(None), 2),
    )

    with SessionLocal() as session:
        print("Računi od 5 do 10, prvih pet:")
        for invoice_row in session.execute(invoices_in_range):
            print(invoice_row)

        print("Donja granica, gornja granica, NULL i netačno, NULL i tačno:")
        print(session.execute(boundaries).one())


if __name__ == "__main__":
    main()
