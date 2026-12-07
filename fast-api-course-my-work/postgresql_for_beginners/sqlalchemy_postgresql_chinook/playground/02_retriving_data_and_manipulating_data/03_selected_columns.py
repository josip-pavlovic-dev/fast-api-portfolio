from sqlalchemy import select

from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Album, InvoiceItem


def main() -> None:
    album_statement = (
        select(Album.album_id, Album.title)
        .order_by(Album.album_id)
        .limit(5)
    )
    line_total = (InvoiceItem.unit_price * InvoiceItem.quantity).label("line_total")
    invoice_statement = select(
        InvoiceItem.invoice_id,
        InvoiceItem.unit_price,
        InvoiceItem.quantity,
        line_total,
    ).order_by(InvoiceItem.invoice_id, InvoiceItem.track_id).limit(5)

    with SessionLocal() as session:
        print(session.execute(album_statement).all())
        print(session.execute(invoice_statement).all())


if __name__ == "__main__":
    main()
