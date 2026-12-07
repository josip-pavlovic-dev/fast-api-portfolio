from sqlalchemy import func, select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice


def main() -> None:
    statement = select(
        func.pg_typeof(Invoice.total),
        func.pg_typeof(Invoice.invoice_date),
        Invoice.total,
        Invoice.invoice_date,
    ).order_by(Invoice.invoice_id).limit(1)

    with SessionLocal() as session:
        row = session.execute(statement).one()
        print(row)
        print(type(row.total).__name__, type(row.invoice_date).__name__)


if __name__ == "__main__":
    main()
