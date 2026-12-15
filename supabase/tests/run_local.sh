#!/usr/bin/env bash
# Runs migrations and RLS tests against a throwaway local Postgres.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
pgbin="${PGBIN:-/usr/lib/postgresql/16/bin}"
tmp="$(mktemp -d)"
trap '"$pgbin/pg_ctl" -D "$tmp/data" stop -m immediate >/dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
"$pgbin/initdb" -D "$tmp/data" -U postgres >/dev/null
"$pgbin/pg_ctl" -D "$tmp/data" -o "-k $tmp -c listen_addresses=''" -w start >/dev/null
psql=(psql -h "$tmp" -U postgres -d postgres -v ON_ERROR_STOP=1 -q)
"${psql[@]}" -f "$here/00_local_shim.sql"
for f in "$here"/../migrations/*.sql; do "${psql[@]}" -f "$f"; done
python3 "$here/../../tool/import_tanzil.py" "$here/fixtures/tanzil_fixture.txt" --surahs 114 > "$tmp/fixture.sql"
chmod a+r "$tmp/fixture.sql"
for t in "$here"/[1-9]*_test.sql; do "${psql[@]}" -v fixture_sql="$tmp/fixture.sql" -f "$t"; done
