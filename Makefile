.PHONY: db-all test-m1 test-m2 test-m3 test-m4 test-m5 test-backend build-frontend dev-backend dev-frontend

db-all:
	bash scripts/run_member_sql.sh all

test-m1:
	bash scripts/run_member_sql.sh m1_phuc

test-m2:
	bash scripts/run_member_sql.sh m2_nam

test-m3:
	bash scripts/run_member_sql.sh m3_nhat

test-m4:
	bash scripts/run_member_sql.sh m4_minh

test-m5:
	bash scripts/run_member_sql.sh m5_tuan

test-backend:
	pytest -q backend/tests

build-frontend:
	cd frontend && npm run build

dev-backend:
	uvicorn app.main:app --app-dir backend --host 0.0.0.0 --port 8000 --reload

dev-frontend:
	cd frontend && npm run dev
