from sqlalchemy import literal, select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import InvoiceItem, Track


def main() -> None:
    tracks_by_media_type = (
        select(Track.track_id, Track.name, Track.media_type_id)
        .where(Track.media_type_id.in_([1, 2]))
        .order_by(Track.name, Track.track_id)
        .limit(5)
    )
    invoice_track_ids = select(InvoiceItem.track_id).where(InvoiceItem.invoice_id == 1)
    tracks_on_invoice = (
        select(Track.track_id, Track.name)
        .where(Track.track_id.in_(invoice_track_ids))
        .order_by(Track.track_id)
    )
    edge_cases = select(
        literal(3).not_in([1, 2, None]),
        literal(5).in_([]),
        literal(5).not_in([]),
    )

    with SessionLocal() as session:
        print("Tip medija 1 ili 2, prvih pet:")
        for media_row in session.execute(tracks_by_media_type):
            print(media_row)

        print("Numere sa računa 1:")
        for invoice_row in session.execute(tracks_on_invoice):
            print(invoice_row)

        print("NOT IN sa NULL, IN prazna lista, NOT IN prazna lista:")
        print(session.execute(edge_cases).one())


if __name__ == "__main__":
    main()
