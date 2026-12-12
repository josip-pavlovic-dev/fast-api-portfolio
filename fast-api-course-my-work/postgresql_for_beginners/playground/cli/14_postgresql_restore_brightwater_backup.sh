#!/usr/bin/env bash
set -euo pipefail

usage() {
    printf 'Upotreba: bash %s <custom|plain> <dump-fajl> <brightwater_restore_ime>\n' "$0" >&2
}

if [[ "$#" -ne 3 ]]; then
    usage
    exit 2
fi

backup_format="$1"
backup_file="$2"
target_database="$3"
case "$backup_format" in
    custom|plain) ;;
    *)
        usage
        exit 2
        ;;
esac

if [[ ! "$target_database" =~ ^brightwater_restore_[A-Za-z0-9_]+$ ]]; then
    printf 'ERROR: Ime cilja mora počinjati sa brightwater_restore_ i sadržati samo slova, brojeve i donju crtu.\n' >&2
    exit 2
fi

if [[ ! -f "$backup_file" || ! -s "$backup_file" ]]; then
    printf 'ERROR: Dump fajl ne postoji ili je prazan: %s\n' "$backup_file" >&2
    exit 2
fi

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
repository_root="$(cd -- "$script_dir/../../../.." && pwd)"
cd "$repository_root"

pg_bin="/usr/lib/postgresql/19/bin"
createdb="$pg_bin/createdb"
pg_restore="$pg_bin/pg_restore"
psql="$pg_bin/psql"
for executable in "$createdb" "$pg_restore" "$psql"; do
    if [[ ! -x "$executable" ]]; then
        printf 'ERROR: PostgreSQL 19 alatka nije pronađena: %s\n' "$executable" >&2
        exit 127
    fi
done

host="/var/run/postgresql"
port="5433"
identity="$("$psql" -X -A -t -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d postgres \
    -c "SELECT current_setting('port') || '|' || (current_setting('server_version_num')::integer / 10000)::text;")"
IFS='|' read -r actual_port actual_major_version <<<"$identity"
if [[ "$actual_port" != "$port" || "$actual_major_version" != "19" ]]; then
    printf 'ERROR: Neočekivani PostgreSQL klaster; restore nije pokrenut: %s\n' "$identity" >&2
    exit 1
fi

if [[ "$backup_format" == "custom" ]]; then
    "$pg_restore" --list "$backup_file" >/dev/null
fi

printf 'Kreiram novu restore bazu: %s\n' "$target_database"
"$createdb" \
    -h "$host" \
    -p "$port" \
    --maintenance-db=postgres \
    --template=template0 \
    --encoding=UTF8 \
    "$target_database"

if [[ "$backup_format" == "custom" ]]; then
    "$pg_restore" \
        -h "$host" \
        -p "$port" \
        --dbname="$target_database" \
        --no-owner \
        --no-privileges \
        --exit-on-error \
        --single-transaction \
        "$backup_file"
else
    "$psql" -X \
        -h "$host" \
        -p "$port" \
        -d "$target_database" \
        -v ON_ERROR_STOP=1 \
        --single-transaction \
        -f "$backup_file"
fi

verification_sql="$repository_root/fast-api-course-my-work/postgresql_for_beginners/sql/12_postgresql_administration_UPDATED/03_backup_restore_verification.sql"
"$psql" -X \
    -h "$host" \
    -p "$port" \
    -d "$target_database" \
    -v ON_ERROR_STOP=1 \
    -f "$verification_sql"

printf 'RESTORE_COMPLETE: %s\n' "$target_database"
printf 'Ova probna baza ostaje dostupna za proveru; skripta je ne briše.\n'
