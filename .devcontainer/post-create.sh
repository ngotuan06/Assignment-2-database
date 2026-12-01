#!/usr/bin/env bash
set -euo pipefail

cd /workspaces/Assignment-2-database

echo "=== [1/5] Activating Git hooks (.githooks) ==="
chmod +x .githooks/pre-commit .githooks/commit-msg scripts/*.sh
git config core.hooksPath .githooks

echo "=== [2/5] Preparing .env for Codespaces ==="
if [ ! -f .env ]; then
  cp .env.example .env
  echo "Created .env from .env.example (MYSQL_HOST=db, MYSQL_DATABASE=recruitment_db)."
fi

echo "=== [3/5] Installing Python Backend & Test dependencies ==="
python -m pip install --upgrade pip --quiet
python -m pip install -r requirements.txt --quiet

echo "=== [4/5] Installing React + Vite Frontend dependencies ==="
if [ -f frontend/package-lock.json ]; then
  (cd frontend && npm ci)
else
  (cd frontend && npm install)
fi

echo "=== [5/5] Initializing MySQL 8.0 (recruitment_db - 20 tables) ==="
for i in $(seq 1 30); do
  if mysqladmin ping -h "${MYSQL_HOST:-db}" -P "${MYSQL_PORT:-3306}" -u "${MYSQL_USER:-root}" "-p${MYSQL_PASSWORD:-root1234}" --silent >/dev/null 2>&1; then
    break
  fi
  echo "Waiting for MySQL 8.0 container (${i}/30)..."
  sleep 2
done

bash scripts/run_member_sql.sh all

echo ""
echo "=========================================================================="
echo " CODESPACE SAN SANG! NHOM 2 (CC03) - DATABASE SYSTEMS (CO2013)"
echo " - Test SQL phan rieng : bash scripts/run_member_sql.sh <m1_phuc|m2_nam|m3_nhat|m4_minh|m5_tuan|all>"
echo " - Chay Backend FastAPI: make dev-backend   (http://localhost:8000/docs)"
echo " - Chay Frontend React : make dev-frontend  (http://localhost:5173)"
echo " - LUU Y QUAN TRONG    : Tao nhanh rieng truoc khi code (xem CONTRIBUTING.md)!"
echo "=========================================================================="
