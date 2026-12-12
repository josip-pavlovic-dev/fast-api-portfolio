#!/usr/bin/env bash
set -euo pipefail

umask 077

usage() {
    printf 'Upotreba: bash %s <before_migration|after_migration>\n' "$0" >&2
}

if [[ "$#" -ne 1 ]]; then
    usage
    exit 2
fi

backup_label="$1"
case "$backup_label" in
    before_migration|after_migration) ;;
    *)
        usage
        exit 2
        ;;
esac

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
repository_root="$(cd -- "$script_dir/../../../.." && pwd)"
cd "$repository_root"

pg_bin="/usr/lib/postgresql/19/bin"
pg_dump="$pg_bin/pg_dump"
pg_restore="$pg_bin/pg_restore"
psql="$pg_bin/psql"
for executable in "$pg_dump" "$pg_restore" "$psql"; do
    if [[ ! -x "$executable" ]]; then
        printf 'ERROR: PostgreSQL 19 alatka nije pronađena: %s\n' "$executable" >&2
        exit 127
    fi
done

if ! command -v mktemp >/dev/null 2>&1 || ! command -v sha256sum >/dev/null 2>&1; then
    printf 'ERROR: Potrebni su mktemp i sha256sum.\n' >&2
    exit 127
fi

host="/var/run/postgresql"
port="5433"
target_database="brightwater_restore_handover_13_02"
identity="$("$psql" -X -A -t -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$target_database" \
    -c "SELECT current_database() || '|' || current_setting('port') || '|' || (current_setting('server_version_num')::integer / 10000)::text || '|' || current_setting('transaction_read_only');")"
IFS='|' read -r actual_database actual_port actual_major_version actual_read_only <<<"$identity"
if [[ "$actual_database" != "$target_database" \
    || "$actual_port" != "$port" \
    || "$actual_major_version" != "19" \
    || "$actual_read_only" != "off" ]]; then
    printf 'ERROR: Neočekivana konekcija; backup nije pokrenut: %s\n' "$identity" >&2
    exit 1
fi

if [[ "$backup_label" == "before_migration" ]]; then
    stage_check="$("$psql" -X -A -t -v ON_ERROR_STOP=1 \
        -h "$host" -p "$port" -d "$target_database" \
        -c "SELECT CASE
                WHEN to_regclass('public.course_migration_history') IS NULL
                 AND to_regclass('public.v_loyalty_proposal') IS NULL
                 AND to_regclass('public.ix_orders_order_date_customer_id') IS NULL
                 AND NOT EXISTS (
                     SELECT 1 FROM information_schema.columns
                     WHERE table_schema = 'public'
                       AND table_name = 'customers'
                       AND column_name = 'new_tier'
                 )
                THEN 'before_migration'
                ELSE 'unexpected_state'
            END;")"
else
    stage_check="$("$psql" -X -A -t -v ON_ERROR_STOP=1 \
        -h "$host" -p "$port" -d "$target_database" \
        -c "SELECT CASE
                WHEN to_regclass('public.course_migration_history') IS NOT NULL
                 AND to_regclass('public.v_loyalty_proposal') IS NOT NULL
                 AND to_regclass('public.ix_orders_order_date_customer_id') IS NOT NULL
                 AND EXISTS (
                     SELECT 1 FROM information_schema.columns
                     WHERE table_schema = 'public'
                       AND table_name = 'customers'
                       AND column_name = 'new_tier'
                 )
                 AND EXISTS (
                     SELECT 1 FROM public.course_migration_history
                     WHERE version = '13_02_001'
                 )
                THEN 'after_migration'
                ELSE 'unexpected_state'
            END;")"
fi
if [[ "$stage_check" != "$backup_label" ]]; then
    printf 'ERROR: Baza nije u stanju koje odgovara backup oznaci %s; dobijeno: %s\n' \
        "$backup_label" "$stage_check" >&2
    exit 1
fi

backup_parent="$repository_root/fast-api-course-my-work/postgresql_for_beginners/playground/backups/13_02"
mkdir -p "$backup_parent"
run_id="$(date -u +%Y%m%dT%H%M%SZ)"
run_directory="$(mktemp -d "$backup_parent/${backup_label}_${run_id}.XXXXXX")"
custom_archive="$run_directory/brightwater.custom"
archive_list="$run_directory/archive_contents.txt"

printf 'Izvor: %s, PostgreSQL %s, port %s\n' "$actual_database" "$actual_major_version" "$actual_port"
printf 'Backup direktorijum: %s\n' "$run_directory"

"$pg_dump" \
    -h "$host" \
    -p "$port" \
    -d "$target_database" \
    --format=custom \
    --file="$custom_archive"

"$pg_restore" --list "$custom_archive" >"$archive_list"
if [[ ! -s "$custom_archive" || ! -s "$archive_list" ]]; then
    printf 'ERROR: Custom arhiva ili njen pregled nedostaje/prazan.\n' >&2
    exit 1
fi

(
    cd "$run_directory"
    sha256sum brightwater.custom archive_contents.txt >SHA256SUMS
    sha256sum --check SHA256SUMS
)

touch "$run_directory/COMPLETE"
printf 'Custom arhiva: %s\n' "$custom_archive"
printf 'Pregled arhive: %s\n' "$archive_list"
printf 'Checksum manifest: %s\n' "$run_directory/SHA256SUMS"
printf 'COMPLETE: %s\n' "$run_directory/COMPLETE"
