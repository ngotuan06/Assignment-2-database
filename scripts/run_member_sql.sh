#!/usr/bin/env bash
set -euo pipefail

MEMBER="${1:-m3_nhat}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -f "$ROOT_DIR/.env" ]]; then
  while IFS='=' read -r key val; do
    key="$(echo "$key" | xargs || true)"
    [[ -z "$key" || "$key" == \#* ]] && continue
    val="${val%$'\r'}"
    if [[ -z "${!key:-}" ]]; then
      export "$key=$val"
    fi
  done < "$ROOT_DIR/.env"
fi

DB_HOST="${MYSQL_HOST:-127.0.0.1}"
DB_PORT="${MYSQL_PORT:-3306}"
DB_USER="${MYSQL_USER:-root}"
DB_PASS="${MYSQL_PASSWORD:-root1234}"

if ! command -v mysql >/dev/null 2>&1; then
  echo "[ERROR] Cannot find 'mysql' CLI client in PATH." >&2
  exit 1
fi

QUEUE=(
  "$ROOT_DIR/database/sql_base/01_schema_chot.sql"
  "$ROOT_DIR/database/sql_base/02_seed_chot.sql"
  "$ROOT_DIR/database/sql_base/03_verify_schema_and_seed.sql"
)

case "$MEMBER" in
  base) ;;
  m1_phuc) QUEUE+=("$ROOT_DIR/database/sql_members/m1_phuc_2452999_queries_2_3.sql") ;;
  m2_nam)  QUEUE+=("$ROOT_DIR/database/sql_members/m2_nam_2452788_triggers_2_2_1.sql") ;;
  m3_nhat)
    QUEUE+=(
      "$ROOT_DIR/database/sql_members/m3_nhat_2412466_crud_2_1_and_fn_2_4_1.sql"
      "$ROOT_DIR/database/sql_members/m3_nhat_2412466_test.sql"
    )
    ;;
  m4_minh) QUEUE+=("$ROOT_DIR/database/sql_members/m4_minh_2452764_fn_2_4_2.sql") ;;
  m5_tuan) QUEUE+=("$ROOT_DIR/database/sql_members/m5_tuan_2453366_derived_2_2_2.sql") ;;
  all)
    QUEUE+=(
      "$ROOT_DIR/database/sql_members/m2_nam_2452788_triggers_2_2_1.sql"
      "$ROOT_DIR/database/sql_members/m5_tuan_2453366_derived_2_2_2.sql"
      "$ROOT_DIR/database/sql_members/m1_phuc_2452999_queries_2_3.sql"
      "$ROOT_DIR/database/sql_members/m3_nhat_2412466_crud_2_1_and_fn_2_4_1.sql"
      "$ROOT_DIR/database/sql_members/m4_minh_2452764_fn_2_4_2.sql"
      "$ROOT_DIR/database/sql_members/m3_nhat_2412466_test.sql"
    )
    ;;
  *)
    echo "[ERROR] Invalid member target '$MEMBER'. Allowed: base | m1_phuc | m2_nam | m3_nhat | m4_minh | m5_tuan | all" >&2
    exit 1
    ;;
esac

export MYSQL_PWD="$DB_PASS"
trap 'unset MYSQL_PWD' EXIT

for sql_file in "${QUEUE[@]}"; do
  echo "[RUN] $sql_file"
  OUT="$(mysql --default-character-set=utf8mb4 -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" < "$sql_file")"
  if [[ -n "$OUT" ]]; then
    echo "$OUT"
    if echo "$OUT" | grep -Eq $'\tFAIL[[:space:]]*$'; then
      echo "[FAIL] SQL verification assertion failed in $sql_file" >&2
      exit 1
    fi
  fi
done

echo "[OK] Completed target '$MEMBER' cleanly on recruitment_db."
