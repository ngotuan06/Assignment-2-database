"""Live MySQL 8.0 integration tests for the 20-table FastAPI Backend."""
from __future__ import annotations

from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health_reports_20_tables() -> None:
    res = client.get("/api/health")
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "ok"
    assert body["table_count"] == 20


def test_lookups_returns_seed_entities() -> None:
    res = client.get("/api/lookups")
    assert res.status_code == 200
    body = res.json()
    assert len(body["companies"]) >= 5
    assert len(body["employers"]) >= 5
    assert len(body["categories"]) >= 5
    assert len(body["candidates"]) >= 5
    assert len(body["resumes"]) >= 5


def test_job_crud_lifecycle_and_mysql_error_translation() -> None:
    # 1. Invalid salary (SalaryMin > SalaryMax) -> 400 VALIDATION_ERROR from sp_InsertJobPosting
    bad_res = client.post(
        "/api/jobs",
        json={
            "company_id": 1,
            "employer_id": 7,
            "title": "Invalid Salary API Job",
            "job_level": "Junior",
            "salary_min": 40000000,
            "salary_max": 20000000,
            "work_address": "TP. Thu Duc, TP.HCM",
            "is_negotiable": 0,
            "employment_type": "Full-time",
            "status": "Active",
            "description": "Test validation error mapping",
            "category_id": 4,
        },
    )
    assert bad_res.status_code == 400
    assert bad_res.json()["error"]["code"] == "VALIDATION_ERROR"

    # 2. Cross-company Employer (#7 belongs to Company #1, tries Company #2) -> 403 FORBIDDEN
    forbidden_res = client.post(
        "/api/jobs",
        json={
            "company_id": 2,
            "employer_id": 7,
            "title": "Cross Company API Job",
            "job_level": "Junior",
            "salary_min": 15000000,
            "salary_max": 25000000,
            "work_address": "Quan 7, TP.HCM",
            "is_negotiable": 0,
            "employment_type": "Full-time",
            "status": "Active",
            "description": "Test forbidden error mapping",
            "category_id": 4,
        },
    )
    assert forbidden_res.status_code == 403
    assert forbidden_res.json()["error"]["code"] == "FORBIDDEN"

    # 3. Valid Create -> Update -> Detail -> Delete lifecycle
    create_res = client.post(
        "/api/jobs",
        json={
            "company_id": 1,
            "employer_id": 7,
            "title": "Pytest Lifecycle Backend Engineer",
            "job_level": "Mid-level",
            "salary_min": 24000000,
            "salary_max": 38000000,
            "work_address": "Khu Cong nghe cao, TP.HCM",
            "is_negotiable": 0,
            "employment_type": "Full-time",
            "working_hours": "Mon-Fri",
            "status": "Active",
            "description": "Automated API test job description",
            "requirement": "Python, FastAPI, MySQL 8.0",
            "category_id": 4,
        },
    )
    assert create_res.status_code == 201
    new_job_id = create_res.json()["job_id"]
    assert new_job_id > 0

    update_res = client.put(
        f"/api/jobs/{new_job_id}",
        json={
            "employer_id": 7,
            "title": "Pytest Lifecycle Backend Engineer Updated",
            "job_level": "Senior",
            "salary_min": 30000000,
            "salary_max": 48000000,
            "work_address": "Quan 1, TP.HCM",
            "is_negotiable": 0,
            "employment_type": "Full-time",
            "working_hours": "Flexible",
            "status": "Paused",
            "description": "Updated description",
            "requirement": "Python 3.11+",
            "category_id": 6,
        },
    )
    assert update_res.status_code == 200

    detail_res = client.get(f"/api/jobs/{new_job_id}")
    assert detail_res.status_code == 200
    assert detail_res.json()["Title"] == "Pytest Lifecycle Backend Engineer Updated"
    assert detail_res.json()["primary_category_id"] == 6

    delete_res = client.delete(f"/api/jobs/{new_job_id}", params={"employer_id": 7})
    assert delete_res.status_code == 200
    assert delete_res.json()["deleted_job_id"] == new_job_id

    # 4. Deleting Job #1 (has candidate applications) -> 409 CONFLICT
    conflict_del = client.delete("/api/jobs/1", params={"employer_id": 7})
    assert conflict_del.status_code == 409
    assert conflict_del.json()["error"]["code"] == "CONFLICT"


def test_search_analytics_and_cursor_functions() -> None:
    jobs_res = client.get("/api/jobs", params={"status": "Active"})
    assert jobs_res.status_code == 200
    assert jobs_res.json()["total"] >= 5

    ana_res = client.get("/api/analytics/companies", params={"min_jobs": 1})
    assert ana_res.status_code == 200
    assert ana_res.json()["total"] >= 1

    score_res = client.get("/api/functions/match-score", params={"candidate_id": 1, "job_id": 1})
    assert score_res.status_code == 200
    assert score_res.json()["match_score"] >= 85
