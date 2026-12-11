from sqlalchemy import text
from sqlalchemy_postgresql_brightwater.db.database import engine


def main() -> None:
    with engine.connect() as connection:
        endpoint = connection.execute(text("""
                SELECT current_database() AS database_name,
                       current_schema() AS schema_name,
                       current_user AS active_role,
                       current_setting('port') AS server_port,
                       version() AS server_version
                """)).one()
        print("PostgreSQL endpoint:", endpoint)

        stores = connection.execute(text("""
                SELECT store_id, store_name, city, state
                FROM public.stores
                ORDER BY store_id
                LIMIT 5
                """))
        for store in stores:
            print(store)


if __name__ == "__main__":
    main()
