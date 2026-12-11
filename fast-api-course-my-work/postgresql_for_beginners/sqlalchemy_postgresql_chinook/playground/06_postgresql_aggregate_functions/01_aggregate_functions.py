from sqlalchemy import func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice


def main() -> None:
    invoice_summary = select(
        func.count().label("invoice_count"),
        func.count(Invoice.total).label("non_null_totals"),
        func.count(func.distinct(Invoice.total)).label("distinct_total_values"),
        func.sum(Invoice.total).label("total_amount"),
        func.avg(Invoice.total).label("average_amount"),
        func.min(Invoice.total).label("minimum_amount"),
        func.max(Invoice.total).label("maximum_amount"),
    ).select_from(Invoice)
    country_summary = (
        select(
            Invoice.billing_country,
            func.count().label("invoice_count"),
            func.sum(Invoice.total).label("invoice_total"),
            func.avg(Invoice.total).label("average_invoice"),
        )
        .group_by(Invoice.billing_country)
        .order_by(func.count().desc(), Invoice.billing_country)
        .limit(5)
    )

    with SessionLocal() as session:
        print("Agregati nad svim računima:")
        print(session.execute(invoice_summary).one())

        print("\nPet država sa najviše računa:")
        for country_row in session.execute(country_summary):
            print(country_row)


if __name__ == "__main__":
    main()
