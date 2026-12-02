from sqlalchemy import func, select
from sqlalchemy.orm import aliased
from sqlalchemy_chinook.db.database import SessionLocal
from sqlalchemy_chinook.models import Employee


def main() -> None:
    manager = aliased(Employee, name="manager")
    direct_report = aliased(Employee, name="direct_report")

    manager_report_pairs = (
        select(
            manager.employee_id.label("manager_id"),
            manager.first_name,
            manager.last_name,
            direct_report.employee_id.label("direct_report_id"),
            direct_report.first_name,
            direct_report.last_name,
            direct_report.title,
        )
        .select_from(direct_report)
        .join(manager, manager.employee_id == direct_report.reports_to)
        .order_by(
            manager.last_name,
            manager.first_name,
            direct_report.last_name,
            direct_report.first_name,
        )
    )
    all_employees_with_managers = (
        select(
            direct_report.employee_id,
            direct_report.first_name,
            direct_report.last_name,
            manager.first_name,
            manager.last_name,
        )
        .select_from(direct_report)
        .outerjoin(manager, manager.employee_id == direct_report.reports_to)
        .order_by(direct_report.employee_id)
    )
    counts = select(
        select(func.count()).select_from(Employee).scalar_subquery(),
        select(func.count())
        .select_from(direct_report)
        .join(manager, manager.employee_id == direct_report.reports_to)
        .scalar_subquery(),
    )

    with SessionLocal() as session:
        print("Manager/report pairs:")
        for pair_row in session.execute(manager_report_pairs):
            print(pair_row)

        print("Employee count, manager/report pair count:")
        print(session.execute(counts).one())

        print("All employees and optional managers:")
        for employee_row in session.execute(all_employees_with_managers):
            print(employee_row)


if __name__ == "__main__":
    main()
