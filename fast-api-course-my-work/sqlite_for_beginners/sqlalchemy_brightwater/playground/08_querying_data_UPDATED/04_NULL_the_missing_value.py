from sqlalchemy import func, or_, select
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Customer, Store


def main() -> None:
    missing_email = (
        select(Customer.customer_id, Customer.first_name, Customer.email)
        .where(Customer.email.is_(None))
        .order_by(Customer.customer_id)
    )
    counts = select(
        func.count().label("svi_redovi"),
        func.count(Customer.email).label("sa_emailom"),
        func.count(Customer.loyalty_tier).label("sa_nivoom"),
    ).select_from(Customer)

    with SessionLocal() as session:
        rows = session.execute(missing_email).all()
        print("Bez emaila:", len(rows))
        print("Brojevi:", session.execute(counts).one())

    report = (
        select(
            Customer.customer_id,
            func.coalesce(Customer.loyalty_tier, "None yet").label("tier"),
            func.ifnull(Customer.email, "(no email)").label("email_za_prikaz"),
        )
        .where(or_(Customer.loyalty_tier.is_(None), Customer.email.is_(None)))
        .order_by(Customer.customer_id)
    )
    store_sizes = select(
        Store.store_name, Store.sq_ft, func.ifnull(Store.sq_ft, 0).label("prikaz")
    ).order_by(Store.store_id)

    with SessionLocal() as session:
        report_rows = session.execute(report).all()
        stores = session.execute(store_sizes).all()
        print("Nedostaje bar jedno:", len(report_rows))
        for store in stores:
            print(store)


if __name__ == "__main__":
    main()
