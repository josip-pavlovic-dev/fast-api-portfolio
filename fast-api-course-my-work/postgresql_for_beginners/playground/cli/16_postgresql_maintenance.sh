#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
repository_root="$(cd -- "$script_dir/../../../.." && pwd)"
cd "$repository_root"

pg_bin="/usr/lib/postgresql/19/bin"
pg_isready="$pg_bin/pg_isready"
psql="$pg_bin/psql"
for executable in "$pg_isready" "$psql"; do
    if [[ ! -x "$executable" ]]; then
        printf 'ERROR: PostgreSQL 19 alatka nije pronađena: %s\n' "$executable" >&2
        exit 127
    fi
done

host="/var/run/postgresql"
port="5433"
expected_major_version="19"
brightwater_database="brightwater_postgresql_practice"
scratch_database="sql_learning"
statistics_sql="$repository_root/fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/05_maintenance.sql"
temp_demo_sql="$repository_root/fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/05_maintenance_temp_demo.sql"

for sql_file in "$statistics_sql" "$temp_demo_sql"; do
    if [[ ! -f "$sql_file" ]]; then
        printf 'ERROR: Nedostaje SQL fajl: %s\n' "$sql_file" >&2
        exit 1
    fi
done

if ! "$pg_isready" -h "$host" -p "$port" -t 3; then
    printf 'ERROR: PostgreSQL ne prihvata konekcije na %s, port %s.\n' "$host" "$port" >&2
    exit 1
fi

verify_target() {
    local expected_database="$1"
    local identity
    local actual_database
    local actual_port
    local actual_major_version

    identity="$("$psql" -X -A -t -w -v ON_ERROR_STOP=1 \
        -h "$host" -p "$port" -d "$expected_database" \
        -c "SELECT current_database() || '|' || current_setting('port') || '|' || (current_setting('server_version_num')::integer / 10000)::text;")"
    IFS='|' read -r actual_database actual_port actual_major_version <<<"$identity"
    if [[ "$actual_database" != "$expected_database" \
        || "$actual_port" != "$port" \
        || "$actual_major_version" != "$expected_major_version" ]]; then
        printf 'ERROR: Neočekivana konekcija; provera je obustavljena: %s\n' "$identity" >&2
        exit 1
    fi
    printf 'Potvrđen cilj: %s, PostgreSQL %s, port %s\n' \
        "$actual_database" "$actual_major_version" "$actual_port"
}

verify_target "$brightwater_database"
verify_target "$scratch_database"

printf '\n1. Read-only pregled statistika Brightwater baze\n'
"$psql" -X -w -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$brightwater_database" \
    -c "BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY" \
    -f "$statistics_sql" \
    -c "COMMIT"

printf '\n2. VACUUM i ANALYZE samo nad TEMP tabelom u sql_learning\n'
"$psql" -X -w -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$scratch_database" \
    -f "$temp_demo_sql"
