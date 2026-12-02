from sqlalchemy import select
from sqlalchemy.orm import aliased
from sqlalchemy_brightwater.db.database import SessionLocal
from sqlalchemy_brightwater.models import Employee
from sqlalchemy import true
from sqlalchemy_brightwater.models import Order, Store


def main() -> None:
    manager = aliased(Employee, name="manager")

    statement = (
        select(
            Employee.employee_id,
            Employee.first_name,
            Employee.last_name,
            Employee.job_title,
            manager.first_name.label("manager_first_name"),
            manager.last_name.label("manager_last_name"),
        )
        .select_from(Employee)
        .outerjoin(manager, Employee.manager_id == manager.employee_id)
        .order_by(Employee.employee_id)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row)

    channels = select(Order.channel.label("channel")).distinct().subquery("channels")

    statement = (
        select(Store.store_name, channels.c.channel)
        .select_from(Store)
        .join(channels, true())
        .order_by(Store.store_name, channels.c.channel)
    )

    with SessionLocal() as session:
        for row in session.execute(statement):
            print(row)


if __name__ == "__main__":
    main()
