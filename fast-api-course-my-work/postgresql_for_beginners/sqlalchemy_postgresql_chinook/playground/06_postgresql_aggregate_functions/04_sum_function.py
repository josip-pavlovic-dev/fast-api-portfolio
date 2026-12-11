from sqlalchemy import Numeric, cast, func, select
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Invoice, InvoiceItem, Track


def main() -> None:
    invoice_summary = select(
        func.count().label("invoice_rows"),
        func.sum(Invoice.total).label("invoice_total"),
        func.sum(Invoice.total)
        .filter(Invoice.billing_country == "USA")
        .label("us_invoice_total"),
    ).select_from(Invoice)
    track_duration_by_album = (
        select(
            Track.album_id,
            func.count().label("track_count"),
            func.sum(Track.milliseconds).label("total_milliseconds"),
            (func.sum(Track.milliseconds) / cast(60_000, Numeric)).label(
                "total_minutes"
            ),
        )
        .group_by(Track.album_id)
        .order_by(Track.album_id)
        .limit(5)
    )
    invoice_item_total = select(
        func.count().label("invoice_item_rows"),
        func.sum(InvoiceItem.unit_price * InvoiceItem.quantity).label(
            "invoice_item_total"
        ),
    ).select_from(InvoiceItem)
    invoice_sum_after_join = (
        select(
            func.sum(Invoice.total).label("sum_after_join"),
            func.sum(Invoice.total.distinct()).label("incorrect_distinct_amount_sum"),
            func.count().label("invoice_item_pairs"),
            func.count(func.distinct(Invoice.invoice_id)).label("distinct_invoices"),
        )
        .select_from(Invoice)
        .join(InvoiceItem, InvoiceItem.invoice_id == Invoice.invoice_id)
    )

    with SessionLocal() as session:
        print("Ukupan i uslovni zbir računa:")
        print(session.execute(invoice_summary).one())

        print("\nZbir trajanja po albumu (prvih pet albuma):")
        for album_row in session.execute(track_duration_by_album):
            print(album_row)

        print("\nZbir stavki računa:")
        print(session.execute(invoice_item_total).one())

        print("\nZbir iznosa nakon spajanja sa stavkama računa:")
        print(session.execute(invoice_sum_after_join).one())


if __name__ == "__main__":
    main()
