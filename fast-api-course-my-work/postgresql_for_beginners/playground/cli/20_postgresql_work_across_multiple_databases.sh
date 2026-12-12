#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
repository_root="$(cd -- "$script_dir/../../../.." && pwd)"
cd "$repository_root"

pg_bin="/usr/lib/postgresql/19/bin"
pg_isready="$pg_bin/pg_isready"
psql="$pg_bin/psql"
python="$repository_root/.venv/bin/python"
for executable in "$pg_isready" "$psql" "$python"; do
    if [[ ! -x "$executable" ]]; then
        printf 'ERROR: Potreban izvršni fajl nije pronađen: %s\n' "$executable" >&2
        exit 127
    fi
done

host="/var/run/postgresql"
port="5433"
expected_major_version="19"
brightwater_database="brightwater_postgresql_practice"
chinook_database="chinook_postgresql_practice"
scratch_database="sql_learning"
course_root="$repository_root/fast-api-course-my-work/postgresql_for_beginners"
sql_demo="$course_root/sql/12_postgresql_administration_UPDATED/09_postgresql_work_across_multiple_databases.sql"
cli_demo="$course_root/playground/cli/20_postgresql_work_across_multiple_databases.txt"
python_demo="$course_root/sqlalchemy_postgresql_brightwater/playground/12_postgresql_administration_UPDATED/09_postgresql_work_across_multiple_databases.py"

for required_file in "$sql_demo" "$cli_demo" "$python_demo"; do
    if [[ ! -f "$required_file" ]]; then
        printf 'ERROR: Nedostaje fajl potreban za lekciju 12/09: %s\n' \
            "$required_file" >&2
        exit 1
    fi
done

if ! "$pg_isready" -h "$host" -p "$port" -t 3; then
    printf 'ERROR: PostgreSQL ne prihvata konekcije na %s, port %s.\n' \
        "$host" "$port" >&2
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
        printf 'ERROR: Neočekivana konekcija; provera je obustavljena: %s\n' \
            "$identity" >&2
        exit 1
    fi
    printf 'Potvrđen cilj: %s, PostgreSQL %s, port %s\n' \
        "$actual_database" "$actual_major_version" "$actual_port"
}

verify_target "$brightwater_database"
verify_target "$chinook_database"
verify_target "$scratch_database"

printf '\n1. psql prebacivanje i read-only upiti nad Brightwater-om i Chinook-om\n'
"$psql" -X -w -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$brightwater_database" \
    -f "$cli_demo"

printf '\n2. SQLAlchemy zasebne read-only sesije i TEMP staging sa rollback-om\n'
PYTHONPATH="$course_root" PYTHONDONTWRITEBYTECODE=1 \
    "$python" "$python_demo"
