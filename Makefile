.PHONY: help db-all test-m1 test-m2 test-m3 test-m4 test-m5 test-backend build-frontend dev-backend dev-frontend

help:
	@echo "Cac lenh tien ich cho Nhom 2 (CC03) tren GitHub Codespaces:"
	@echo "  make db-all          - Nap 20 bang + Seed + chay tat ca 5 module SQL"
	@echo "  make test-m1         - Chay SQL Mục 2.3 (Nguyen Dinh Phuc)"
	@echo "  make test-m2         - Chay SQL Mục 2.2.1 (Nguyen Hoai Nam)"
	@echo "  make test-m3         - Chay SQL Mục 2.1 & 2.4.1 + 12 test (Huynh Minh Nhat)"
	@echo "  make test-m4         - Chay SQL Mục 2.4.2 (Pham Nguyen Nhat Minh)"
	@echo "  make test-m5         - Chay SQL Mục 2.2.2 (Than Ngo Tuan)"
	@echo "  make test-backend    - Chay bo test FastAPI Backend (pytest)"
	@echo "  make build-frontend  - Kiem tra TypeScript & build Frontend"
	@echo "  make dev-backend     - Khoi dong FastAPI Backend tai cong 8000"
	@echo "  make dev-frontend    - Khoi dong React + Vite Frontend tai cong 5173"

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
