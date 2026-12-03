import csv
from pathlib import Path

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL


def main() -> None:
    course_dir = Path(__file__).resolve().parents[3]
    main_db = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "brightwater.db"
    )
    csv_path = (
        course_dir
        / "07_course_updates_intro"
        / "SQLite_course_lesson_files"
        / "new_signups.csv"
    )

    if not main_db.exists():
        raise FileNotFoundError(f"Nedostaje main baza: {main_db}")
    if not csv_path.exists():
        raise FileNotFoundError(f"Nedostaje CSV fajl: {csv_path}")

    with csv_path.open("r", encoding="utf-8-sig", newline="") as csv_file:
        staging_rows = [
            {
                "first_name": row["first_name"],
                "last_name": row["last_name"],
                "email": row["email"],
                "phone": row["phone"],
                "state": row["state"],
                "signed_up_on": row["signed_up_on"],
            }
            for row in csv.DictReader(csv_file)
        ]

    main_url = URL.create(
        "sqlite+pysqlite",
        database=main_db.as_uri(),
        query={"mode": "ro", "uri": "true"},
    )
    engine = create_engine(main_url)

    with engine.begin() as connection:
        connection.exec_driver_sql("""
            CREATE TEMP TABLE customer_staging (
                first_name TEXT,
                last_name TEXT,
                email TEXT,
                phone TEXT,
                state TEXT,
                signed_up_on TEXT
            )
            """)
        connection.exec_driver_sql(
            "ALTER TABLE customer_staging ADD COLUMN phone_cleaned TEXT"
        )
        connection.exec_driver_sql(
            "ALTER TABLE customer_staging ADD COLUMN phone_status TEXT"
        )
        connection.exec_driver_sql(
            "ALTER TABLE customer_staging ADD COLUMN email_status TEXT"
        )
        connection.exec_driver_sql(
            "ALTER TABLE customer_staging ADD COLUMN date_status TEXT"
        )
        connection.exec_driver_sql(
            "ALTER TABLE customer_staging ADD COLUMN load_status TEXT"
        )

        connection.execute(
            text("""
                INSERT INTO customer_staging (
                    first_name,
                    last_name,
                    email,
                    phone,
                    state,
                    signed_up_on
                )
                VALUES (
                    :first_name,
                    :last_name,
                    :email,
                    :phone,
                    :state,
                    :signed_up_on
                )
                """),
            staging_rows,
        )

        profile = connection.execute(text("""
                SELECT
                    COUNT(*) AS staging_rows,
                    SUM(CASE WHEN trim(COALESCE(first_name, '')) = '' THEN 1 ELSE 0 END) AS first_name_blank,
                    SUM(CASE WHEN trim(COALESCE(last_name, '')) = '' THEN 1 ELSE 0 END) AS last_name_blank,
                    SUM(CASE WHEN trim(COALESCE(email, '')) = '' THEN 1 ELSE 0 END) AS email_blank,
                    SUM(CASE WHEN trim(COALESCE(phone, '')) = '' THEN 1 ELSE 0 END) AS phone_blank,
                    SUM(CASE WHEN trim(COALESCE(state, '')) = '' THEN 1 ELSE 0 END) AS state_blank,
                    SUM(CASE WHEN trim(COALESCE(signed_up_on, '')) = '' THEN 1 ELSE 0 END) AS signed_up_on_blank
                FROM customer_staging
                """)).mappings().one()

        connection.execute(text("""
                UPDATE customer_staging
                SET
                    first_name = upper(substr(trim(first_name), 1, 1))
                                 || lower(substr(trim(first_name), 2)),
                    last_name = CASE
                        WHEN instr(trim(last_name), '''') > 0 THEN
                            upper(substr(trim(last_name), 1, 1))
                            || lower(substr(trim(last_name), 2,
                                        instr(trim(last_name), '''') - 2))
                            || substr(trim(last_name), instr(trim(last_name), ''''), 1)
                            || upper(substr(trim(last_name),
                                           instr(trim(last_name), '''') + 1, 1))
                            || lower(substr(trim(last_name),
                                           instr(trim(last_name), '''') + 2))
                        ELSE
                            upper(substr(trim(last_name), 1, 1))
                            || lower(substr(trim(last_name), 2))
                    END,
                    email = lower(trim(email)),
                    state = upper(trim(state)),
                    signed_up_on = trim(signed_up_on)
                """))

        connection.execute(text("""
                UPDATE customer_staging
                SET phone_cleaned = replace(
                    replace(
                        replace(
                            replace(
                                replace(
                                    replace(COALESCE(phone, ''), '(', ''),
                                    ')', ''
                                ),
                                '-', ''
                            ),
                            '.', ''
                        ),
                        ' ', ''
                    ),
                    '+', ''
                )
                """))

        connection.execute(text("""
                UPDATE customer_staging
                SET phone_cleaned = CASE
                    WHEN length(phone_cleaned) = 11
                     AND substr(phone_cleaned, 1, 1) = '1'
                    THEN substr(phone_cleaned, 2)
                    ELSE phone_cleaned
                END
                """))

        connection.execute(text("""
                UPDATE customer_staging
                SET phone_status = CASE
                    WHEN length(phone_cleaned) = 10
                     AND phone_cleaned NOT GLOB '*[^0-9]*'
                    THEN 'VALID'
                    ELSE 'REVIEW'
                END
                """))

        connection.execute(text("""
                UPDATE customer_staging
                SET email_status = CASE
                    WHEN instr(email, '@') > 1
                     AND instr(substr(email, instr(email, '@') + 1), '.') > 1
                     AND substr(email, -1) <> '.'
                    THEN 'VALID'
                    ELSE 'REVIEW'
                END
                """))

        connection.execute(text("""
                UPDATE customer_staging
                SET date_status = CASE
                    WHEN signed_up_on IS NOT NULL
                     AND trim(signed_up_on) <> ''
                     AND date(trim(signed_up_on)) = trim(signed_up_on)
                    THEN 'VALID'
                    ELSE 'REVIEW'
                END
                """))

        duplicate_groups = connection.execute(text("""
                SELECT email, COUNT(*) AS duplicate_count
                FROM customer_staging
                GROUP BY email
                HAVING COUNT(*) > 1
                ORDER BY email
                """)).mappings().all()

        connection.exec_driver_sql("""
            WITH ranked AS (
                SELECT
                    rowid AS staging_row_id,
                    row_number() OVER (
                        PARTITION BY email
                        ORDER BY rowid
                    ) AS duplicate_rank
                FROM customer_staging
            )
            DELETE FROM customer_staging
            WHERE rowid IN (
                SELECT staging_row_id
                FROM ranked
                WHERE duplicate_rank > 1
            )
            """)

        rows_after_dedupe = connection.scalar(
            text("SELECT COUNT(*) FROM customer_staging")
        )

        invalid_emails = connection.execute(text("""
                SELECT rowid, email
                FROM customer_staging
                WHERE email_status <> 'VALID'
                ORDER BY rowid
                """)).mappings().all()

        existing_customers = connection.execute(text("""
                SELECT s.rowid, s.email, c.customer_id
                FROM customer_staging AS s
                JOIN main.customers AS c
                  ON lower(trim(c.email)) = s.email
                ORDER BY s.rowid
                """)).mappings().all()

        connection.execute(text("""
                UPDATE customer_staging
                SET load_status = CASE
                    WHEN email_status <> 'VALID' THEN 'INVALID_EMAIL'
                    WHEN EXISTS (
                        SELECT 1
                        FROM main.customers AS c
                        WHERE lower(trim(c.email)) = customer_staging.email
                    ) THEN 'EXISTING_CUSTOMER'
                    WHEN phone_status <> 'VALID' THEN 'PHONE_REVIEW'
                    WHEN date_status <> 'VALID' THEN 'DATE_REVIEW'
                    ELSE 'READY'
                END
                """))

        load_statuses = connection.execute(text("""
                SELECT load_status, COUNT(*) AS rows
                FROM customer_staging
                GROUP BY load_status
                ORDER BY load_status
                """)).mappings().all()

        ready_rows = connection.execute(text("""
                SELECT
                    first_name,
                    last_name,
                    email,
                    phone_cleaned,
                    state,
                    signed_up_on
                FROM customer_staging
                WHERE load_status = 'READY'
                ORDER BY rowid
                """)).mappings().all()

        print("Staging profile:", dict(profile))
        print("Duplicate groups:")
        for row in duplicate_groups:
            print(dict(row))
        print("Rows after dedupe:", rows_after_dedupe)
        print("Invalid emails:")
        for row in invalid_emails:
            print(dict(row))
        print("Existing Brightwater customers:")
        for row in existing_customers:
            print(dict(row))
        print("Load statuses:")
        for row in load_statuses:
            print(dict(row))
        print("READY rows:")
        for row in ready_rows:
            print(dict(row))

    engine.dispose()


if __name__ == "__main__":
    main()
