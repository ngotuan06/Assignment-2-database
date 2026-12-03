"""Typed Pydantic schemas aligned 1-to-1 with Final.drawio (20 tables)."""
from __future__ import annotations

from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field

JobLevelLiteral = Literal[
    "Intern", "Fresher", "Junior", "Mid-level", "Senior", "Leader", "Manager", "Director"
]
EmploymentTypeLiteral = Literal[
    "Full-time", "Part-time", "Contract", "Internship", "Freelance"
]
JobStatusLiteral = Literal["Draft", "Active", "Paused", "Closed", "Expired"]
ApplicationStatusLiteral = Literal[
    "Submitted", "Reviewing", "Interviewing", "Offered", "Accepted", "Rejected", "Withdrawn"
]


class JobCreatePayload(BaseModel):
    """Payload for Section 2.1.1 sp_InsertJobPosting (15 parameters)."""

    company_id: int = Field(..., gt=0)
    employer_id: int = Field(..., gt=0)
    title: str = Field(..., min_length=1, max_length=300)
    job_level: JobLevelLiteral = "Junior"
    salary_min: float | None = None
    salary_max: float | None = None
    work_address: str = Field(..., min_length=1, max_length=500)
    is_negotiable: int = Field(default=0, ge=0, le=1)
    employment_type: EmploymentTypeLiteral = "Full-time"
    working_hours: str | None = Field(default=None, max_length=100)
    posted_date: datetime | None = None
    status: JobStatusLiteral = "Active"
    description: str = Field(..., min_length=1)
    requirement: str | None = None
    category_id: int = Field(..., gt=0)


class JobUpdatePayload(BaseModel):
    """Payload for Section 2.1.2 sp_UpdateJobPosting (14 parameters with path job_id)."""

    employer_id: int = Field(..., gt=0)
    title: str = Field(..., min_length=1, max_length=300)
    job_level: JobLevelLiteral = "Junior"
    salary_min: float | None = None
    salary_max: float | None = None
    work_address: str = Field(..., min_length=1, max_length=500)
    is_negotiable: int = Field(default=0, ge=0, le=1)
    employment_type: EmploymentTypeLiteral = "Full-time"
    working_hours: str | None = Field(default=None, max_length=100)
    status: JobStatusLiteral = "Active"
    description: str = Field(..., min_length=1)
    requirement: str | None = None
    category_id: int | None = Field(default=None, gt=0)


class ApplicationCreatePayload(BaseModel):
    """Payload to submit a candidate application (fires Section 2.2.1 INSERT trigger)."""

    job_id: int = Field(..., gt=0)
    resume_id: int = Field(..., gt=0)
    status: ApplicationStatusLiteral = "Submitted"
    cover_letter: str | None = Field(default=None, max_length=2000)


class ApplicationUpdatePayload(BaseModel):
    """Payload to update an application (fires Section 2.2.1 UPDATE trigger)."""

    job_id: int = Field(..., gt=0)
    resume_id: int = Field(..., gt=0)
    status: ApplicationStatusLiteral
    cover_letter: str | None = Field(default=None, max_length=2000)
