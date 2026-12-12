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
database="brightwater_postgresql_practice"
sql_file="$repository_root/fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/04_health_checks.sql"
if [[ ! -f "$sql_file" ]]; then
    printf 'ERROR: Nedostaje SQL fajl za health proveru: %s\n' "$sql_file" >&2
    exit 1
fi

if ! "$pg_isready" -h "$host" -p "$port" -t 3; then
    printf 'ERROR: PostgreSQL ne prihvata konekcije na %s, port %s.\n' "$host" "$port" >&2
    exit 1
fi

identity="$("$psql" -X -A -t -w -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$database" \
    -c "SELECT current_database() || '|' || current_setting('port') || '|' || (current_setting('server_version_num')::integer / 10000)::text;")"
IFS='|' read -r actual_database actual_port actual_major_version <<<"$identity"
if [[ "$actual_database" != "$database" || "$actual_port" != "$port" || "$actual_major_version" != "19" ]]; then
    printf 'ERROR: Neočekivana konekcija; provera je obustavljena: %s\n' "$identity" >&2
    exit 1
fi

printf 'Povezan server: %s, PostgreSQL %s, port %s\n' "$actual_database" "$actual_major_version" "$actual_port"
"$psql" -X -w -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$database" \
    -c "BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ READ ONLY" \
    -f "$sql_file" \
    -c "COMMIT"
