#!/usr/bin/env bash
set -euo pipefail

umask 077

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
source_database="brightwater_postgresql_practice"
identity="$("$psql" -X -A -t -v ON_ERROR_STOP=1 \
    -h "$host" -p "$port" -d "$source_database" \
    -c "SELECT current_database() || '|' || current_setting('port') || '|' || (current_setting('server_version_num')::integer / 10000)::text;")"
IFS='|' read -r actual_database actual_port actual_major_version <<<"$identity"
if [[ "$actual_database" != "$source_database" || "$actual_port" != "$port" || "$actual_major_version" != "19" ]]; then
    printf 'ERROR: Neočekivana konekcija; backup nije pokrenut: %s\n' "$identity" >&2
    exit 1
fi

backup_parent="$repository_root/fast-api-course-my-work/postgresql_for_beginners/playground/backups/12_03"
mkdir -p "$backup_parent"
run_id="$(date -u +%Y%m%dT%H%M%SZ)"
run_directory="$(mktemp -d "$backup_parent/$run_id.XXXXXX")"
custom_archive="$run_directory/brightwater.custom"
plain_dump="$run_directory/brightwater.sql"
archive_list="$run_directory/archive_contents.txt"

printf 'Izvor: %s, PostgreSQL %s, port %s\n' "$actual_database" "$actual_major_version" "$actual_port"
printf 'Backup direktorijum: %s\n' "$run_directory"

"$pg_dump" \
    -h "$host" \
    -p "$port" \
    -d "$source_database" \
    --format=custom \
    --file="$custom_archive"

"$pg_restore" --list "$custom_archive" >"$archive_list"
"$pg_restore" \
    --no-owner \
    --no-privileges \
    --file="$plain_dump" \
    "$custom_archive"

for output_file in "$custom_archive" "$plain_dump" "$archive_list"; do
    if [[ ! -s "$output_file" ]]; then
        printf 'ERROR: Očekivani izlaz nedostaje ili je prazan: %s\n' "$output_file" >&2
        exit 1
    fi
done

(
    cd "$run_directory"
    sha256sum brightwater.custom brightwater.sql archive_contents.txt >SHA256SUMS
    sha256sum --check SHA256SUMS
)

touch "$run_directory/COMPLETE"
printf 'Custom arhiva: %s\n' "$custom_archive"
printf 'Plain SQL dump: %s\n' "$plain_dump"
printf 'Checksum manifest: %s\n' "$run_directory/SHA256SUMS"
printf 'COMPLETE: %s\n' "$run_directory/COMPLETE"
