from sqlalchemy import func, or_, select
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal
from sqlalchemy_postgresql_brightwater.models import Customer, Store


def main() -> None:
    missing_email_statement = (
        select(
            Customer.customer_id,
            Customer.first_name,
            Customer.last_name,
            Customer.email,
        )
        .where(Customer.email.is_(None))
        .order_by(Customer.customer_id)
        .limit(5)
    )
    customer_counts_statement = select(
        func.count().label("all_customers"),
        func.count(Customer.email).label("customers_with_email"),
        func.count(Customer.loyalty_tier).label("customers_with_tier"),
        func.count(func.distinct(Customer.email)).label("distinct_non_null_emails"),
    ).select_from(Customer)
    missing_email_count_statement = (
        select(func.count()).select_from(Customer).where(Customer.email.is_(None))
    )
    missing_either_count_statement = (
        select(func.count())
        .select_from(Customer)
        .where(or_(Customer.email.is_(None), Customer.loyalty_tier.is_(None)))
    )
    missing_both_count_statement = (
        select(func.count())
        .select_from(Customer)
        .where(Customer.email.is_(None), Customer.loyalty_tier.is_(None))
    )
    empty_email_count_statement = (
        select(func.count()).select_from(Customer).where(Customer.email == "")
    )
    missing_email_report = (
        select(
            Customer.customer_id,
            Customer.first_name,
            func.coalesce(Customer.loyalty_tier, "None yet").label("tier_for_display"),
            func.coalesce(Customer.email, "(no email)").label("email_for_display"),
            Customer.email.is_distinct_from(None).label("email_differs_from_null"),
            Customer.email.is_not_distinct_from(None).label(
                "email_is_not_distinct_from_null"
            ),
        )
        .where(or_(Customer.email.is_(None), Customer.loyalty_tier.is_(None)))
        .order_by(Customer.email.is_not(None), Customer.customer_id)
        .limit(5)
    )
    store_area_stats_statement = select(
        func.count().label("stores"),
        func.count(Store.sq_ft).label("stores_with_known_area"),
        func.avg(Store.sq_ft).label("average_known_area"),
        func.avg(func.coalesce(Store.sq_ft, 0)).label(
            "average_if_missing_area_is_zero"
        ),
    ).select_from(Store)
    store_area_report = select(
        Store.store_id,
        Store.store_name,
        Store.sq_ft.label("stored_value"),
        func.coalesce(Store.sq_ft, 0).label("display_value"),
    ).order_by(Store.store_id)

    with SessionLocal() as session:
        print("Kupci bez emaila:", session.scalar(missing_email_count_statement))
        print("Primeri kupaca bez emaila:")
        for missing_email_row in session.execute(missing_email_statement):
            print(missing_email_row)
        print("COUNT primeri:", session.execute(customer_counts_statement).one())
        print(
            "Kupci kojima nedostaje bar jedno polje:",
            session.scalar(missing_either_count_statement),
        )
        print(
            "Kupci kojima nedostaju oba polja:",
            session.scalar(missing_both_count_statement),
        )
        print(
            "Prazni email stringovi:",
            session.scalar(empty_email_count_statement),
        )

        print("COALESCE i null-bezbedno poređenje:")
        for missing_email_report_row in session.execute(missing_email_report):
            print(missing_email_report_row)

        print("Statistika površina prodavnica:")
        print(session.execute(store_area_stats_statement).one())
        print("Izvorna i prikazana vrednost površine:")
        for store_area_row in session.execute(store_area_report):
            print(store_area_row)


if __name__ == "__main__":
    main()
