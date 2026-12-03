import type {
  ApplicationCreateInput,
  ApplicationRow,
  ApplicationUpdateInput,
  CompanyAnalyticsRow,
  JobCreateInput,
  JobDetail,
  JobPostingRow,
  JobUpdateInput,
  LookupsResponse,
} from '../types/recruitment';

async function requestJson<T>(url: string, init?: RequestInit): Promise<T> {
  const response = await fetch(url, {
    ...init,
    headers: {
      'Content-Type': 'application/json',
      ...(init?.headers ?? {}),
    },
  });

  const data = await response.json().catch(() => ({}));
  if (!response.ok) {
    const apiMessage =
      data?.error?.message ||
      (Array.isArray(data?.detail)
        ? data.detail.map((d: { msg?: string }) => d.msg).join('; ')
        : data?.detail) ||
      `HTTP ${response.status}`;
    throw new Error(String(apiMessage));
  }
  return data as T;
}

export const api = {
  getLookups(): Promise<LookupsResponse> {
    return requestJson<LookupsResponse>('/api/lookups');
  },

  searchJobs(params: {
    keyword?: string;
    category_id?: number | '';
    location?: string;
    job_level?: string;
    employment_type?: string;
    min_salary?: number | '';
    status?: string;
    sort_by?: string;
  }): Promise<{ items: JobPostingRow[]; total: number }> {
    const qs = new URLSearchParams();
    if (params.keyword?.trim()) qs.set('keyword', params.keyword.trim());
    if (params.category_id !== '' && params.category_id !== undefined) {
      qs.set('category_id', String(params.category_id));
    }
    if (params.location?.trim()) qs.set('location', params.location.trim());
    if (params.job_level) qs.set('job_level', params.job_level);
    if (params.employment_type) qs.set('employment_type', params.employment_type);
    if (params.min_salary !== '' && params.min_salary !== undefined) {
      qs.set('min_salary', String(params.min_salary));
    }
    if (params.status) qs.set('status', params.status);
    if (params.sort_by) qs.set('sort_by', params.sort_by);
    return requestJson(`/api/jobs?${qs.toString()}`);
  },

  getJobDetail(jobId: number): Promise<JobDetail> {
    return requestJson<JobDetail>(`/api/jobs/${jobId}`);
  },

  createJob(payload: JobCreateInput): Promise<{ job_id: number; message: string }> {
    return requestJson('/api/jobs', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  updateJob(jobId: number, payload: JobUpdateInput): Promise<{ job_id: number; message: string }> {
    return requestJson(`/api/jobs/${jobId}`, {
      method: 'PUT',
      body: JSON.stringify(payload),
    });
  },

  deleteJob(jobId: number, employerId: number): Promise<{ deleted_job_id: number; message: string }> {
    return requestJson(`/api/jobs/${jobId}?employer_id=${employerId}`, {
      method: 'DELETE',
    });
  },

  getCompanyAnalytics(params: {
    industry_id?: number | '';
    posted_from?: string;
    posted_to?: string;
    min_jobs?: number;
    min_applications?: number;
    sort_by?: string;
  }): Promise<{ items: CompanyAnalyticsRow[]; total: number }> {
    const qs = new URLSearchParams();
    if (params.industry_id !== '' && params.industry_id !== undefined) {
      qs.set('industry_id', String(params.industry_id));
    }
    if (params.posted_from) qs.set('posted_from', params.posted_from);
    if (params.posted_to) qs.set('posted_to', params.posted_to);
    qs.set('min_jobs', String(params.min_jobs ?? 1));
    qs.set('min_applications', String(params.min_applications ?? 0));
    qs.set('sort_by', params.sort_by ?? 'total_applications');
    return requestJson(`/api/analytics/companies?${qs.toString()}`);
  },

  getMatchScore(candidateId: number, jobId: number): Promise<{ match_score: number }> {
    return requestJson(`/api/functions/match-score?candidate_id=${candidateId}&job_id=${jobId}`);
  },

  getResumeExperience(
    resumeId: number,
  ): Promise<{ experience_months: number; experience_years: number }> {
    return requestJson(`/api/functions/resume-experience?resume_id=${resumeId}`);
  },

  getApplications(): Promise<{ items: ApplicationRow[]; total: number }> {
    return requestJson('/api/applications');
  },

  createApplication(
    payload: ApplicationCreateInput,
  ): Promise<{ application_id: number; message: string }> {
    return requestJson('/api/applications', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },

  updateApplication(
    applicationId: number,
    payload: ApplicationUpdateInput,
  ): Promise<{ application_id: number; message: string }> {
    return requestJson(`/api/applications/${applicationId}`, {
      method: 'PUT',
      body: JSON.stringify(payload),
    });
  },

  deleteApplication(
    applicationId: number,
  ): Promise<{ deleted_application_id: number; message: string }> {
    return requestJson(`/api/applications/${applicationId}`, {
      method: 'DELETE',
    });
  },
};
