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


def test_search_filters_and_sorting_via_2_3() -> None:
    # Filter by parent CategoryID = 1 (Software Engineering) should match jobs in child categories 4, 5, 6
    cat_res = client.get(
        "/api/jobs",
        params={"keyword": "Python", "category_id": 1, "status": "Active", "sort_by": "salary_desc"},
    )
    assert cat_res.status_code == 200
    items = cat_res.json()["items"]
    assert len(items) >= 1
    assert items[0]["Categories"]
    assert items[0]["RequiredSkills"]

    # Analytics filter on IndustryID = 1 with HAVING & multiple sort options
    for sort_opt in ("total_applications", "avg_salary", "total_jobs"):
        ana = client.get(
            "/api/analytics/companies",
            params={"industry_id": 1, "min_jobs": 1, "min_applications": 1, "sort_by": sort_opt},
        )
        assert ana.status_code == 200
        assert ana.json()["total"] >= 1


def test_resume_experience_function_2_4_2() -> None:
    # Resume #1 has overlapping ranges (18m + 21m with 6m overlap) -> merged = 33 months
    ok_res = client.get("/api/functions/resume-experience", params={"resume_id": 1})
    assert ok_res.status_code == 200
    assert ok_res.json()["experience_months"] == 33
    assert ok_res.json()["experience_years"] == 2.8

    bad_res = client.get("/api/functions/resume-experience", params={"resume_id": -1})
    assert bad_res.status_code == 400
    assert bad_res.json()["error"]["code"] == "VALIDATION_ERROR"

    missing_res = client.get("/api/functions/resume-experience", params={"resume_id": 9999})
    assert missing_res.status_code == 404
    assert missing_res.json()["error"]["code"] == "NOT_FOUND"


def test_derived_trigger_chain_2_2_2_via_api() -> None:
    def _counts() -> tuple[int, int]:
        lk = client.get("/api/lookups").json()
        comp1 = next(c for c in lk["companies"] if c["CompanyID"] == 1)
        ind1 = next(i for i in lk["industries"] if i["IndustryID"] == 1)
        return int(comp1["Open_Positions"]), int(ind1["JobCount"])

    b0, a0 = _counts()
    created = client.post(
        "/api/jobs",
        json={
            "company_id": 1,
            "employer_id": 7,
            "title": "Trigger Chain Verification Job",
            "job_level": "Junior",
            "salary_min": 18000000,
            "salary_max": 28000000,
            "work_address": "TP.HCM",
            "is_negotiable": 0,
            "employment_type": "Full-time",
            "status": "Active",
            "description": "Verify B -> A derived trigger via FastAPI",
            "category_id": 4,
        },
    )
    assert created.status_code == 201
    job_id = created.json()["job_id"]

    try:
        b1, a1 = _counts()
        assert b1 == b0 + 1
        assert a1 == a0 + 1

        closed = client.put(
            f"/api/jobs/{job_id}",
            json={
                "employer_id": 7,
                "title": "Trigger Chain Verification Job",
                "job_level": "Junior",
                "salary_min": 18000000,
                "salary_max": 28000000,
                "work_address": "TP.HCM",
                "is_negotiable": 0,
                "employment_type": "Full-time",
                "status": "Closed",
                "description": "Verify B -> A derived trigger decrement on update",
                "category_id": 4,
            },
        )
        assert closed.status_code == 200
        b2, a2 = _counts()
        assert b2 == b0
        assert a2 == a0
    finally:
        del_res = client.delete(f"/api/jobs/{job_id}", params={"employer_id": 7})
        assert del_res.status_code == 200


def test_applications_endpoints_and_trigger_2_2_1() -> None:
    list_res = client.get("/api/applications")
    assert list_res.status_code == 200
    assert list_res.json()["total"] >= 5

    # Closed Job #7 -> 403 FORBIDDEN via trg_2_2_1_application_before_insert
    closed_res = client.post(
        "/api/applications",
        json={"job_id": 7, "resume_id": 1, "status": "Submitted", "cover_letter": "Apply to closed job"},
    )
    assert closed_res.status_code == 403
    assert closed_res.json()["error"]["code"] == "FORBIDDEN"

    # Candidate #1 already has active app on Job #1 with Resume #1 -> 2nd CV Resume #2 hits 409 CONFLICT
    dup_res = client.post(
        "/api/applications",
        json={"job_id": 1, "resume_id": 2, "status": "Submitted", "cover_letter": "Duplicate active app"},
    )
    assert dup_res.status_code == 409
    assert dup_res.json()["error"]["code"] == "CONFLICT"

    # Valid application on Active Job #6 using Resume #1 -> 201 Created
    ok_res = client.post(
        "/api/applications",
        json={"job_id": 6, "resume_id": 1, "status": "Submitted", "cover_letter": "Automated test cover letter"},
    )
    assert ok_res.status_code == 201
    app_id = ok_res.json()["application_id"]
    assert app_id > 0

    try:
        # Swapping ResumeID to another candidate's CV (#4) -> 403 FORBIDDEN via trg_2_2_1_application_before_update
        swap_err = client.put(
            f"/api/applications/{app_id}",
            json={"job_id": 6, "resume_id": 4, "status": "Reviewing", "cover_letter": "Wrong owner"},
        )
        assert swap_err.status_code == 403
        assert swap_err.json()["error"]["code"] == "FORBIDDEN"

        # Valid update using same candidate's 2nd CV (#2) & status 'Reviewing' -> 200 OK
        upd_ok = client.put(
            f"/api/applications/{app_id}",
            json={"job_id": 6, "resume_id": 2, "status": "Reviewing", "cover_letter": "Updated cover letter"},
        )
        assert upd_ok.status_code == 200
    finally:
        del_res = client.delete(f"/api/applications/{app_id}")
        assert del_res.status_code == 200
