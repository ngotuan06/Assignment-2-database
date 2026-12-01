#!/usr/bin/env bash
set -euo pipefail

cd /workspaces/Assignment-2-database

chmod +x .githooks/pre-commit .githooks/commit-msg scripts/*.sh
git config core.hooksPath .githooks

if [ ! -f .env ]; then
  cp .env.example .env
fi

python -m pip install --upgrade pip --quiet
python -m pip install -r requirements.txt --quiet

(cd frontend && npm install)

for i in $(seq 1 30); do
  if mysqladmin ping -h "${MYSQL_HOST:-db}" -P "${MYSQL_PORT:-3306}" -u "${MYSQL_USER:-root}" "-p${MYSQL_PASSWORD:-root1234}" --silent >/dev/null 2>&1; then
    break
  fi
  sleep 2
done

bash scripts/run_member_sql.sh all
echo "Codespace da cai dat xong (MySQL 8.0 - recruitment_db)."
