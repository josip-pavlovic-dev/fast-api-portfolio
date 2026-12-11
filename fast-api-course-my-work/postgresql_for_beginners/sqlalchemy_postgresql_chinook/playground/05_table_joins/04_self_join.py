from sqlalchemy import func, select
from sqlalchemy.orm import aliased
from sqlalchemy_postgresql_chinook.db.database import SessionLocal
from sqlalchemy_postgresql_chinook.models import Employee


def main() -> None:
    manager = aliased(Employee, name="manager")
    direct_report = aliased(Employee, name="direct_report")

    manager_report_pairs = (
        select(
            manager.employee_id.label("manager_id"),
            manager.first_name.label("manager_first_name"),
            manager.last_name.label("manager_last_name"),
            direct_report.employee_id.label("direct_report_id"),
            direct_report.first_name.label("direct_report_first_name"),
            direct_report.last_name.label("direct_report_last_name"),
            direct_report.title.label("direct_report_title"),
        )
        .select_from(direct_report)
        .join(manager, manager.employee_id == direct_report.reports_to)
        .order_by(manager.employee_id, direct_report.employee_id)
    )
    pair_summary = (
        select(
            func.count().label("manager_report_pairs"),
            func.count(func.distinct(direct_report.employee_id)).label(
                "employees_with_manager"
            ),
            func.count(func.distinct(manager.employee_id)).label(
                "managers_with_reports"
            ),
        )
        .select_from(direct_report)
        .join(manager, manager.employee_id == direct_report.reports_to)
    )
    all_employees = (
        select(
            direct_report.employee_id.label("employee_id"),
            direct_report.first_name.label("employee_first_name"),
            direct_report.last_name.label("employee_last_name"),
            manager.employee_id.label("manager_id"),
            manager.first_name.label("manager_first_name"),
            manager.last_name.label("manager_last_name"),
        )
        .select_from(direct_report)
        .outerjoin(manager, manager.employee_id == direct_report.reports_to)
        .order_by(direct_report.employee_id)
    )
    employees_without_manager = (
        select(
            direct_report.employee_id,
            direct_report.first_name,
            direct_report.last_name,
        )
        .select_from(direct_report)
        .outerjoin(manager, manager.employee_id == direct_report.reports_to)
        .where(manager.employee_id.is_(None))
        .order_by(direct_report.employee_id)
    )
    direct_report_counts = (
        select(
            manager.employee_id.label("manager_id"),
            manager.first_name.label("manager_first_name"),
            manager.last_name.label("manager_last_name"),
            func.count(direct_report.employee_id).label("direct_report_count"),
        )
        .select_from(manager)
        .outerjoin(direct_report, direct_report.reports_to == manager.employee_id)
        .group_by(manager.employee_id, manager.first_name, manager.last_name)
        .order_by(manager.employee_id)
    )

    with SessionLocal() as session:
        print("Zaposleni sa neposrednim rukovodiocem:")
        for manager_report_row in session.execute(manager_report_pairs):
            print(manager_report_row)

        print("\nBroj parova, zaposlenih sa rukovodiocem i rukovodilaca:")
        print(session.execute(pair_summary).one())

        print("\nSvi zaposleni i njihovi rukovodioci:")
        for employee_manager_row in session.execute(all_employees):
            print(employee_manager_row)

        print("\nZaposleni bez rukovodioca:")
        print(session.execute(employees_without_manager).all())

        print("\nBroj direktnih izveštaja po zaposlenom:")
        for manager_report_count_row in session.execute(direct_report_counts):
            print(manager_report_count_row)


if __name__ == "__main__":
    main()
