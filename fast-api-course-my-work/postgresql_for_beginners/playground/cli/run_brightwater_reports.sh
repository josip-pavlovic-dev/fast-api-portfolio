#!/usr/bin/env bash
set -euo pipefail

umask 077

script_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
repository_root="$(cd -- "$script_dir/../../../.." && pwd)"
output_parent="$repository_root/fast-api-course-my-work/postgresql_for_beginners/playground/exports/12_02_cli"
run_id="$(date -u +%Y%m%dT%H%M%SZ)"

if ! command -v psql >/dev/null 2>&1; then
    printf 'ERROR: psql nije pronađen u PATH-u.\n' >&2
    exit 127
fi

mkdir -p "$output_parent"
report_directory="$(mktemp -d "$output_parent/$run_id.XXXXXX")"
cd "$repository_root"

printf 'Pokrećem Brightwater izveštaje; izlaz: %s\n' "$report_directory"

psql -X \
    -v ON_ERROR_STOP=1 \
    -v "output_dir=$report_directory" \
    -h /var/run/postgresql \
    -p 5433 \
    -d brightwater_postgresql_practice \
    -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/11_postgresql_weekly_report.txt \
    -f fast-api-course-my-work/postgresql_for_beginners/playground/cli/12_postgresql_discontinued_products.txt

touch "$report_directory/COMPLETE"
printf 'Izveštaji su uspešno završeni: %s\n' "$report_directory"
