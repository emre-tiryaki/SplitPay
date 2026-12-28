#!/usr/bin/env bash
# Usage: PGHOST=... PGUSER=... supabase/tests/run.sh
# Creates and drops its own database, never touches an existing one.
set -euo pipefail
cd "$(dirname "$0")/.."
db="splitpay_test_$$"
createdb "$db"
trap 'dropdb "$db"' EXIT
for file in tests/supabase_stub.sql migrations/*.sql tests/policies_test.sql; do
  psql -X -q -v ON_ERROR_STOP=1 -d "$db" -o /dev/null -f "$file"
done
echo "Database tests passed"
