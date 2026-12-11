from sqlalchemy import text
from sqlalchemy_postgresql_brightwater.db.database import engine


def main() -> None:
    with engine.connect() as connection:
        status = connection.execute(text("""
                SELECT current_database() AS database_name,
                       current_user AS active_role,
                       current_setting('port') AS server_port,
                       role.rolcreatedb,
                       role.rolsuper
                FROM pg_roles AS role
                WHERE role.rolname = current_user
                """)).mappings().one()

    print("Read-only provera PostgreSQL konekcije i privilegija:")
    for name, value in status.items():
        print(f"{name}: {value}")
    print(
        "Ovaj SQLAlchemy primer ne kreira niti briše bazu. "
        "Za lifecycle vežbu koriste se odobrene createdb/dropdb komande."
    )


if __name__ == "__main__":
    main()
