from __future__ import annotations

import secrets
import time

from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL, Connection
from sqlalchemy.exc import DBAPIError
from sqlalchemy.orm import Session
from sqlalchemy.pool import NullPool
from sqlalchemy_postgresql_brightwater.db.database import SessionLocal


def verify_brightwater_connection(session: Session) -> dict[str, object]:
    identity = session.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                (current_setting('server_version_num')::integer / 10000)
                    AS server_major_version,
                current_setting('transaction_read_only') AS transaction_read_only,
                current_setting('transaction_isolation') AS transaction_isolation
            """)).mappings().one()
    if (
        identity["database_name"] != "brightwater_postgresql_practice"
        or identity["server_port"] != "5433"
        or identity["server_major_version"] != 19
        or identity["transaction_read_only"] != "on"
        or identity["transaction_isolation"] != "repeatable read"
    ):
        raise RuntimeError(
            "Neočekivana Brightwater konekcija ili režim transakcije: "
            f"{dict(identity)}"
        )
    return dict(identity)


def inspect_brightwater_security() -> None:
    with SessionLocal() as session:
        session.execute(
            text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY")
        )
        identity = verify_brightwater_connection(session)
        settings = session.execute(text("""
                SELECT name, setting, unit, context, source
                FROM pg_settings
                WHERE name IN (
                    'lock_timeout',
                    'statement_timeout',
                    'idle_in_transaction_session_timeout',
                    'transaction_timeout',
                    'default_transaction_read_only'
                )
                ORDER BY name
                """)).mappings().all()
        role = session.execute(text("""
                SELECT
                    rolname,
                    rolsuper,
                    rolcreaterole,
                    rolcreatedb,
                    rolreplication,
                    rolbypassrls
                FROM pg_roles
                WHERE rolname = current_user
                """)).mappings().one()
        privileges = session.execute(text("""
                SELECT
                    current_user AS role_name,
                    has_database_privilege(
                        current_user, current_database(), 'CONNECT'
                    ) AS can_connect,
                    has_database_privilege(
                        current_user, current_database(), 'CREATE'
                    ) AS can_create_schema,
                    has_schema_privilege(
                        current_user, 'public', 'USAGE'
                    ) AS can_use_public_schema,
                    has_schema_privilege(
                        current_user, 'public', 'CREATE'
                    ) AS can_create_in_public,
                    has_table_privilege(
                        current_user, 'public.products', 'SELECT'
                    ) AS can_select_products,
                    has_table_privilege(
                        current_user, 'public.products', 'INSERT'
                    ) AS can_insert_products
                """)).mappings().one()
        ssl = session.execute(text("""
                SELECT ssl, version, cipher
                FROM pg_stat_ssl
                WHERE pid = pg_backend_pid()
                """)).mappings().one()
        locks = session.execute(text("""
                SELECT locktype, mode, granted, count(*) AS lock_count
                FROM pg_locks
                WHERE pid = pg_backend_pid()
                GROUP BY locktype, mode, granted
                ORDER BY locktype, mode, granted
                """)).mappings().all()
        blocked_sessions = session.execute(text("""
                SELECT count(*) AS blocked_sessions
                FROM pg_stat_activity AS activity
                WHERE activity.datname = current_database()
                  AND cardinality(pg_blocking_pids(activity.pid)) > 0
                """)).mappings().one()
        bound_value = session.execute(
            text("SELECT :value AS bound_value"),
            {"value": "O'Reilly"},
        ).scalar_one()

    print("Brightwater connection:", identity)
    print("Runtime settings:", [dict(row) for row in settings])
    print("Current role attributes:", dict(role))
    print("Effective privileges:", dict(privileges))
    print("TLS for this backend:", dict(ssl))
    print("Current backend locks:", [dict(row) for row in locks])
    print("Sessions currently blocked by locks:", dict(blocked_sessions))
    print("Bound value remains data:", bound_value)


def verify_sql_learning_connection(connection: Connection) -> dict[str, object]:
    identity = connection.execute(text("""
            SELECT
                current_database() AS database_name,
                current_setting('port') AS server_port,
                (current_setting('server_version_num')::integer / 10000)
                    AS server_major_version,
                current_setting('transaction_read_only') AS transaction_read_only
            """)).mappings().one()
    if (
        identity["database_name"] != "sql_learning"
        or identity["server_port"] != "5433"
        or identity["server_major_version"] != 19
        or identity["transaction_read_only"] != "off"
    ):
        raise RuntimeError(
            "Advisory-lock demo zahteva sql_learning PostgreSQL 19/5433 "
            f"u read-write režimu; dobijeno {dict(identity)}"
        )
    return dict(identity)


def run_lock_timeout_demo() -> None:
    database_url = URL.create(
        "postgresql+psycopg",
        database="sql_learning",
        query={"host": "/var/run/postgresql", "port": "5433"},
    )
    engine = create_engine(
        database_url,
        poolclass=NullPool,
        pool_pre_ping=True,
    )
    try:
        with engine.connect() as blocker, engine.connect() as waiter:
            blocker_transaction = blocker.begin()
            waiter_transaction = None
            try:
                waiter_transaction = waiter.begin()
                blocker_identity = verify_sql_learning_connection(blocker)
                waiter_identity = verify_sql_learning_connection(waiter)

                lock_key: int | None = None
                for _ in range(20):
                    candidate = secrets.randbits(63)
                    acquired = blocker.execute(
                        text("SELECT pg_try_advisory_xact_lock(:lock_key)"),
                        {"lock_key": candidate},
                    ).scalar_one()
                    if acquired:
                        lock_key = candidate
                        break
                if lock_key is None:
                    raise RuntimeError(
                        "Nije pronađen slobodan transaction advisory lock ključ."
                    )

                original_lock_timeout = str(
                    waiter.execute(
                        text("SELECT current_setting('lock_timeout')")
                    ).scalar_one()
                )
                local_lock_timeout = waiter.execute(
                    text("SELECT set_config('lock_timeout', :timeout, true)"),
                    {"timeout": "350ms"},
                ).scalar_one()
                if local_lock_timeout != "350ms":
                    raise RuntimeError(
                        "PostgreSQL nije primenio očekivani transaction-local "
                        f"lock_timeout: {local_lock_timeout!r}"
                    )

                started_at = time.perf_counter()
                try:
                    waiter.execute(
                        text("SELECT pg_advisory_xact_lock(:lock_key)"),
                        {"lock_key": lock_key},
                    )
                except DBAPIError as error:
                    elapsed_ms = (time.perf_counter() - started_at) * 1000
                    sqlstate = getattr(error.orig, "sqlstate", None)
                    if sqlstate != "55P03":
                        raise RuntimeError(
                            "Očekivan je SQLSTATE 55P03 za lock_timeout, "
                            f"dobijeno je {sqlstate!r}."
                        ) from error
                    print(
                        "Čekajuća konekcija dobila je očekivani lock_timeout "
                        f"(SQLSTATE {sqlstate}, približno {elapsed_ms:.0f} ms)."
                    )
                else:
                    raise RuntimeError(
                        "Čekajuća konekcija je dobila lock umesto da istekne timeout."
                    )
            finally:
                if waiter_transaction is not None and waiter_transaction.is_active:
                    waiter_transaction.rollback()
                if blocker_transaction.is_active:
                    blocker_transaction.rollback()

            restored_lock_timeout = str(
                waiter.execute(
                    text("SELECT current_setting('lock_timeout')")
                ).scalar_one()
            )
            if restored_lock_timeout != original_lock_timeout:
                raise RuntimeError(
                    "ROLLBACK nije vratio prethodni lock_timeout: "
                    f"pre={original_lock_timeout!r}, posle={restored_lock_timeout!r}"
                )
            print("sql_learning blocker connection:", blocker_identity)
            print("sql_learning waiter connection:", waiter_identity)
            print("lock_timeout posle ROLLBACK-a:", restored_lock_timeout)
            print("Obe advisory-lock transakcije su vraćene.")
    finally:
        engine.dispose()


def main() -> None:
    inspect_brightwater_security()
    run_lock_timeout_demo()


if __name__ == "__main__":
    main()
