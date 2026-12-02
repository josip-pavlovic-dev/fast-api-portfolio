from sqlalchemy import select
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Customer


def main() -> None:
    city = select(Customer.city).distinct().order_by(Customer.city).limit(10)
    country_city = (
        select(Customer.country, Customer.city)
        .distinct()
        .order_by(Customer.country, Customer.city)
    )
    city_nocase = Customer.city.collate("NOCASE")
    city_nocase_distinct = (
        select(city_nocase.label("city")).distinct().order_by(city_nocase)
    )

    with SessionLocal() as session:
        print("Distinct cities:")
        for city_row in session.execute(city):
            print(city_row)

        print("Distinct country/city pairs:")
        for country_city_row in session.execute(country_city):
            print(country_city_row)

        print("First 10 cities using SQLite NOCASE:")
        for nocase_row in session.execute(city_nocase_distinct.limit(10)):
            print(nocase_row)


if __name__ == "__main__":
    main()
