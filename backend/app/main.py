"""FastAPI Application connecting Screens 3.1, 3.2, 3.3 to recruitment_db (20 tables).

Author (Backend & Section 2.1 / 2.4.1): Huynh Minh Nhat (2412466)
"""
from __future__ import annotations

from datetime import date
from typing import Any

from fastapi import Depends, FastAPI, Query, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.core.errors import AppError
from app.db.mysql import DatabaseClient
from app.schemas.recruitment import (
    ApplicationCreatePayload,
    ApplicationUpdatePayload,
    JobCreatePayload,
    JobUpdatePayload,
)


def get_db() -> DatabaseClient:
    """Dependency providing a DatabaseClient bound to recruitment_db."""
    return DatabaseClient()


def create_app() -> FastAPI:
    """Create and configure the Group 2 Recruitment Platform API."""
    application = FastAPI(
        title="CO2013 Group 2 — Online Recruitment Platform API (20 Tables)",
        version="2.0.0",
        description="REST API connecting Screens 3.1, 3.2, 3.3 directly to MySQL 8.0 Stored Procedures & Functions.",
    )

    application.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )

    @application.exception_handler(AppError)
    async def handle_app_error(_request: Request, exc: AppError) -> JSONResponse:
        return JSONResponse(
            status_code=exc.status_code,
            content={"error": {"code": exc.code, "message": exc.message}},
        )

    @application.get("/api/health")
    def health_check(db: DatabaseClient = Depends(get_db)) -> dict[str, Any]:
        row = db.query_one(
            "SELECT COUNT(*) AS table_count FROM information_schema.tables "
            "WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE'"
        )
        return {
            "status": "ok",
            "database": "recruitment_db",
            "table_count": int(row["table_count"]) if row else 0,
        }

    @application.get("/api/lookups")
    def get_lookups(db: DatabaseClient = Depends(get_db)) -> dict[str, Any]:
        companies = db.query_all(
            "SELECT CompanyID, Company_Name, City, VerifiedStatus, Open_Positions, MainIndustryID "
            "FROM COMPANY ORDER BY CompanyID ASC"
        )
        employers = db.query_all(
            "SELECT e.UserID AS EmployerID, CONCAT(u.Last_Name, ' ', u.First_Name) AS FullName, "
            "u.Email, e.CompanyID, c.Company_Name, e.Work_Position, e.Business_License_Status "
            "FROM EMPLOYER e "
            "INNER JOIN `USER` u ON e.UserID = u.UserID "
            "INNER JOIN COMPANY c ON e.CompanyID = c.CompanyID "
            "ORDER BY e.UserID ASC"
        )
        categories = db.query_all(
            "SELECT CategoryID, CategoryName, Level, ParentID FROM JOB_CATEGORY ORDER BY Level ASC, CategoryID ASC"
        )
        industries = db.query_all(
            "SELECT IndustryID, IndustryCode, IndustryName, Level, JobCount FROM INDUSTRY ORDER BY IndustryID ASC"
        )
        candidates = db.query_all(
            "SELECT cand.UserID AS CandidateID, CONCAT(u.Last_Name, ' ', u.First_Name) AS FullName, "
            "cand.Years_Of_Experience, cand.Expected_Position, cand.Wage_Min, cand.Wage_Max "
            "FROM CANDIDATE cand INNER JOIN `USER` u ON cand.UserID = u.UserID "
            "ORDER BY cand.UserID ASC"
        )
        resumes = db.query_all(
            "SELECT r.ResumeID, r.CandidateID, CONCAT(u.Last_Name, ' ', u.First_Name) AS CandidateName, "
            "r.Title, r.Resume_Type, r.Is_Default, r.Total_Years_Experience "
            "FROM RESUME r INNER JOIN `USER` u ON r.CandidateID = u.UserID "
            "ORDER BY r.ResumeID ASC"
        )
        return {
            "companies": companies,
            "employers": employers,
            "categories": categories,
            "industries": industries,
            "candidates": candidates,
            "resumes": resumes,
        }

    # -------------------------------------------------------------------------
    # Screen 3.2 & Section 2.3.1 — Search / Filter / Sort Job Postings
    # -------------------------------------------------------------------------
    @application.get("/api/jobs")
    def search_jobs(
        keyword: str | None = Query(default=None),
        category_id: int | None = Query(default=None),
        location: str | None = Query(default=None),
        job_level: str | None = Query(default=None),
        employment_type: str | None = Query(default=None),
        min_salary: float | None = Query(default=None),
        status: str | None = Query(default="ALL"),
        sort_by: str = Query(default="newest"),
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        items = db.call_procedure(
            "sp_SearchJobPostings",
            (keyword, category_id, location, job_level, employment_type, min_salary, status, sort_by),
        )
        return {"items": items, "total": len(items)}

    @application.get("/api/jobs/{job_id}")
    def get_job_detail(job_id: int, db: DatabaseClient = Depends(get_db)) -> dict[str, Any]:
        job = db.query_one(
            "SELECT jp.*, c.Company_Name, c.City AS CompanyCity "
            "FROM JOB_POSTING jp INNER JOIN COMPANY c ON jp.CompanyID = c.CompanyID "
            "WHERE jp.JobID = %s",
            (job_id,),
        )
        if not job:
            raise AppError(404, "NOT_FOUND", f"[NOT_FOUND] JobID {job_id} does not exist.")
        categories = db.query_all(
            "SELECT jic.CategoryID, jc.CategoryName "
            "FROM JOB_IN_CATEGORY jic INNER JOIN JOB_CATEGORY jc ON jic.CategoryID = jc.CategoryID "
            "WHERE jic.JobID = %s ORDER BY jic.CategoryID ASC",
            (job_id,),
        )
        skills = db.query_all(
            "SELECT js.SkillID, s.SkillName, js.RequiredLevel "
            "FROM JOB_SKILL js INNER JOIN SKILL s ON js.SkillID = s.SkillID "
            "WHERE js.JobID = %s ORDER BY s.SkillName ASC",
            (job_id,),
        )
        job["categories"] = categories
        job["primary_category_id"] = categories[0]["CategoryID"] if categories else None
        job["skills"] = skills
        return job

    # -------------------------------------------------------------------------
    # Screen 3.1 & 3.2 — Insert / Update / Delete via Section 2.1 Procedures
    # -------------------------------------------------------------------------
    @application.post("/api/jobs", status_code=201)
    def create_job(payload: JobCreatePayload, db: DatabaseClient = Depends(get_db)) -> dict[str, Any]:
        rows = db.call_procedure(
            "sp_InsertJobPosting",
            (
                payload.company_id,
                payload.employer_id,
                payload.title,
                payload.job_level,
                payload.salary_min,
                payload.salary_max,
                payload.work_address,
                payload.is_negotiable,
                payload.employment_type,
                payload.working_hours,
                payload.posted_date,
                payload.status,
                payload.description,
                payload.requirement,
                payload.category_id,
            ),
            commit=True,
        )
        new_id = int(rows[0]["job_id"]) if rows else 0
        return {"job_id": new_id, "message": "Created job posting via sp_InsertJobPosting."}

    @application.put("/api/jobs/{job_id}")
    def update_job(
        job_id: int,
        payload: JobUpdatePayload,
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        rows = db.call_procedure(
            "sp_UpdateJobPosting",
            (
                job_id,
                payload.employer_id,
                payload.title,
                payload.job_level,
                payload.salary_min,
                payload.salary_max,
                payload.work_address,
                payload.is_negotiable,
                payload.employment_type,
                payload.working_hours,
                payload.status,
                payload.description,
                payload.requirement,
                payload.category_id,
            ),
            commit=True,
        )
        updated_id = int(rows[0]["job_id"]) if rows else job_id
        return {"job_id": updated_id, "message": "Updated job posting via sp_UpdateJobPosting."}

    @application.delete("/api/jobs/{job_id}")
    def delete_job(
        job_id: int,
        employer_id: int = Query(..., gt=0),
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        rows = db.call_procedure("sp_DeleteJobPosting", (job_id, employer_id), commit=True)
        deleted_id = int(rows[0]["deleted_job_id"]) if rows else job_id
        return {"deleted_job_id": deleted_id, "message": "Deleted job posting via sp_DeleteJobPosting."}

    # -------------------------------------------------------------------------
    # Screen 3.3 — Section 2.3.2 Analytics & Section 2.4 Cursor Functions
    # -------------------------------------------------------------------------
    @application.get("/api/analytics/companies")
    def get_company_analytics(
        industry_id: int | None = Query(default=None),
        posted_from: date | None = Query(default=None),
        posted_to: date | None = Query(default=None),
        min_jobs: int = Query(default=1, ge=0),
        min_applications: int = Query(default=0, ge=0),
        sort_by: str = Query(default="total_applications"),
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        items = db.call_procedure(
            "sp_GetCompanyRecruitmentAnalytics",
            (industry_id, posted_from, posted_to, min_jobs, min_applications, sort_by),
        )
        return {"items": items, "total": len(items)}

    @application.get("/api/functions/match-score")
    def evaluate_match_score(
        candidate_id: int = Query(...),
        job_id: int = Query(...),
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        score = db.call_scalar_function("fn_CalculateCandidateJobMatchScore", (candidate_id, job_id))
        return {"candidate_id": candidate_id, "job_id": job_id, "match_score": int(score or 0)}

    @application.get("/api/functions/resume-experience")
    def evaluate_resume_experience(
        resume_id: int = Query(...),
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        months = db.call_scalar_function("fn_CalculateResumeExperienceMonths", (resume_id,))
        m_val = int(months or 0)
        return {
            "resume_id": resume_id,
            "experience_months": m_val,
            "experience_years": round(m_val / 12.0, 1),
        }

    # -------------------------------------------------------------------------
    # Applications (live demonstration of Section 2.2.1 triggers)
    # -------------------------------------------------------------------------
    @application.get("/api/applications")
    def list_applications(db: DatabaseClient = Depends(get_db)) -> dict[str, Any]:
        items = db.query_all(
            "SELECT a.ApplicationID, a.JobID, jp.Title AS JobTitle, jp.Status AS JobStatus, "
            "c.Company_Name, a.ResumeID, r.Title AS ResumeTitle, r.CandidateID, "
            "CONCAT(u.Last_Name, ' ', u.First_Name) AS CandidateName, "
            "a.Applied_Date, a.Status, a.Cover_Letter, a.Processing_Days "
            "FROM APPLICATION a "
            "INNER JOIN JOB_POSTING jp ON a.JobID = jp.JobID "
            "INNER JOIN COMPANY c ON jp.CompanyID = c.CompanyID "
            "INNER JOIN RESUME r ON a.ResumeID = r.ResumeID "
            "INNER JOIN `USER` u ON r.CandidateID = u.UserID "
            "ORDER BY a.ApplicationID DESC"
        )
        return {"items": items, "total": len(items)}

    @application.post("/api/applications", status_code=201)
    def create_application(
        payload: ApplicationCreatePayload,
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        new_id = db.execute(
            "INSERT INTO APPLICATION (JobID, ResumeID, Status, Cover_Letter) VALUES (%s, %s, %s, %s)",
            (payload.job_id, payload.resume_id, payload.status, payload.cover_letter),
            commit=True,
        )
        return {"application_id": new_id, "message": "Đã nộp hồ sơ ứng tuyển thành công."}

    @application.put("/api/applications/{application_id}")
    def update_application(
        application_id: int,
        payload: ApplicationUpdatePayload,
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        existing = db.query_one(
            "SELECT ApplicationID FROM APPLICATION WHERE ApplicationID = %s",
            (application_id,),
        )
        if not existing:
            raise AppError(404, "NOT_FOUND", f"[NOT_FOUND] ApplicationID {application_id} does not exist.")
        db.execute(
            "UPDATE APPLICATION SET JobID = %s, ResumeID = %s, Status = %s, Cover_Letter = %s "
            "WHERE ApplicationID = %s",
            (payload.job_id, payload.resume_id, payload.status, payload.cover_letter, application_id),
            commit=True,
        )
        return {"application_id": application_id, "message": "Đã cập nhật đơn ứng tuyển thành công."}

    @application.delete("/api/applications/{application_id}")
    def delete_application(
        application_id: int,
        db: DatabaseClient = Depends(get_db),
    ) -> dict[str, Any]:
        existing = db.query_one(
            "SELECT ApplicationID FROM APPLICATION WHERE ApplicationID = %s",
            (application_id,),
        )
        if not existing:
            raise AppError(404, "NOT_FOUND", f"[NOT_FOUND] ApplicationID {application_id} does not exist.")
        db.execute("DELETE FROM APPLICATION WHERE ApplicationID = %s", (application_id,), commit=True)
        return {"deleted_application_id": application_id, "message": "Đã xóa đơn ứng tuyển thành công."}

    return application


app = create_app()
