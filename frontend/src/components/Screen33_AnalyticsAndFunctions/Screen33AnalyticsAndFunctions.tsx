/**
 * MÀN HÌNH 3.3 — THỐNG KÊ TUYỂN DỤNG (`sp_GetCompanyRecruitmentAnalytics` - GROUP BY / HAVING)
 * & TRÌNH DIỄN 2 HÀM DÙNG CURSOR MỤC 2.4 (`fn_CalculateCandidateJobMatchScore` & `fn_CalculateResumeExperienceMonths`)
 * Thành viên phụ trách: Phạm Nguyễn Nhật Minh (2452764) & Nguyễn Đình Phúc (2452999)
 * Ranh giới file (CONTRIBUTING.md): frontend/src/components/Screen33_AnalyticsAndFunctions/
 */
import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type {
  CompanyAnalyticsRow,
  JobPostingRow,
  LookupsResponse,
} from '../../types/recruitment';

interface Screen33Props {
  lookups: LookupsResponse;
  refreshTrigger: number;
}

export function Screen33AnalyticsAndFunctions({ lookups, refreshTrigger }: Screen33Props) {
  const [industryId, setIndustryId] = useState<number | ''>('');
  const [postedFrom, setPostedFrom] = useState('');
  const [postedTo, setPostedTo] = useState('');
  const [minJobs, setMinJobs] = useState(1);
  const [minApplications, setMinApplications] = useState(0);
  const [sortBy, setSortBy] = useState('total_applications');
  const [rows, setRows] = useState<CompanyAnalyticsRow[]>([]);

  const [jobs, setJobs] = useState<JobPostingRow[]>([]);
  const [selectedCandidateId, setSelectedCandidateId] = useState<number>(
    lookups.candidates[0]?.CandidateID ?? 1,
  );
  const [selectedJobId, setSelectedJobId] = useState<number>(1);
  const [matchScore, setMatchScore] = useState<number | null>(null);

  const [selectedResumeId, setSelectedResumeId] = useState<number>(
    lookups.resumes[0]?.ResumeID ?? 1,
  );
  const [expResult, setExpResult] = useState<{ months: number; years: number } | null>(null);
  const [fnError, setFnError] = useState<string | null>(null);

  const loadAnalytics = useCallback(async () => {
    try {
      const [anaRes, jobsRes] = await Promise.all([
        api.getCompanyAnalytics({
          industry_id: industryId,
          posted_from: postedFrom || undefined,
          posted_to: postedTo || undefined,
          min_jobs: minJobs,
          min_applications: minApplications,
          sort_by: sortBy,
        }),
        api.searchJobs({ status: 'ALL', sort_by: 'newest' }),
      ]);
      setRows(anaRes.items);
      setJobs(jobsRes.items);
    } catch (err) {
      setFnError(err instanceof Error ? err.message : String(err));
    }
  }, [industryId, postedFrom, postedTo, minJobs, minApplications, sortBy]);

  useEffect(() => {
    void loadAnalytics();
  }, [loadAnalytics, refreshTrigger]);

  const handleFilterAnalytics = (e: FormEvent) => {
    e.preventDefault();
    setFnError(null);
    void loadAnalytics();
  };

  const handleRunMatchScore = async () => {
    setFnError(null);
    try {
      const res = await api.getMatchScore(selectedCandidateId, selectedJobId);
      setMatchScore(res.match_score);
    } catch (err) {
      setFnError(err instanceof Error ? err.message : String(err));
    }
  };

  const handleRunResumeExperience = async () => {
    setFnError(null);
    try {
      const res = await api.getResumeExperience(selectedResumeId);
      setExpResult({ months: res.experience_months, years: res.experience_years });
    } catch (err) {
      setFnError(err instanceof Error ? err.message : String(err));
    }
  };

  return (
    <div className="space-y-6">
      {fnError && (
        <div className="rounded-lg border border-red-200 bg-red-50 p-3 text-sm font-medium text-red-800">
          {fnError}
        </div>
      )}

      {/* Phần A: Bảng thống kê Mục 2.3.2 (Aggregate + GROUP BY + HAVING) */}
      <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
        <h2 className="text-lg font-bold text-emerald-900">
          Màn hình 3.3 (Phần A) — Thống kê Tuyển dụng Công ty (`sp_GetCompanyRecruitmentAnalytics`)
        </h2>
        <p className="mb-4 text-sm text-slate-600">
          Truy vấn liên bảng dùng `COUNT / SUM / AVG / MAX` + `WHERE` + `GROUP BY` + `HAVING` + `ORDER BY`
        </p>

        <form
          onSubmit={handleFilterAnalytics}
          className="mb-4 grid grid-cols-1 gap-3 rounded-lg bg-slate-50 p-4 md:grid-cols-6"
        >
          <select
            value={industryId}
            onChange={(e) => setIndustryId(e.target.value === '' ? '' : Number(e.target.value))}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="">-- Mọi Ngành chính (WHERE) --</option>
            {lookups.industries.map((ind) => (
              <option key={ind.IndustryID} value={ind.IndustryID}>
                {ind.IndustryName} (JobCount={ind.JobCount})
              </option>
            ))}
          </select>
          <input
            type="date"
            value={postedFrom}
            onChange={(e) => setPostedFrom(e.target.value)}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <input
            type="date"
            value={postedTo}
            onChange={(e) => setPostedTo(e.target.value)}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <input
            type="number"
            min={0}
            value={minJobs}
            onChange={(e) => setMinJobs(Number(e.target.value))}
            placeholder="HAVING Min Jobs"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <input
            type="number"
            min={0}
            value={minApplications}
            onChange={(e) => setMinApplications(Number(e.target.value))}
            placeholder="HAVING Min Apps"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <div className="flex gap-2">
            <select
              value={sortBy}
              onChange={(e) => setSortBy(e.target.value)}
              className="w-full rounded-lg border border-slate-300 bg-white px-2 py-2 text-sm"
            >
              <option value="total_applications">Tổng đơn giảm dần</option>
              <option value="avg_salary_desc">Lương TB giảm dần</option>
              <option value="total_jobs_desc">Số tin giảm dần</option>
            </select>
            <button
              type="submit"
              className="shrink-0 rounded-lg bg-emerald-700 px-3 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
            >
              Chạy
            </button>
          </div>
        </form>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-slate-200 bg-slate-100 text-xs uppercase text-slate-700">
                <th className="px-3 py-2">Công ty</th>
                <th className="px-3 py-2">Ngành chính</th>
                <th className="px-3 py-2 text-center">Open_Positions (B)</th>
                <th className="px-3 py-2 text-center">Số tin kỳ lọc</th>
                <th className="px-3 py-2 text-center">Tổng đơn</th>
                <th className="px-3 py-2 text-right">Lương trần TB</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {rows.map((r) => (
                <tr key={r.CompanyID} className="hover:bg-slate-50">
                  <td className="px-3 py-2.5 font-semibold text-slate-900">
                    {r.Company_Name}{' '}
                    <span className="text-xs font-normal text-slate-500">({r.City})</span>
                  </td>
                  <td className="px-3 py-2.5 text-slate-700">{r.MainIndustry}</td>
                  <td className="px-3 py-2.5 text-center font-semibold text-emerald-700">
                    {r.Open_Positions}
                  </td>
                  <td className="px-3 py-2.5 text-center">{r.TotalJobsInPeriod}</td>
                  <td className="px-3 py-2.5 text-center font-semibold">{r.TotalApplications}</td>
                  <td className="px-3 py-2.5 text-right">
                    {(r.AvgMaxSalary / 1_000_000).toFixed(1)} triệu VND
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Phần B: Trình diễn 2 Hàm dùng CURSOR Mục 2.4 */}
      <div className="grid grid-cols-1 gap-6 md:grid-cols-2">
        <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
          <h3 className="text-base font-bold text-emerald-900">
            Hàm 2.4.1 — `fn_CalculateCandidateJobMatchScore` (Cursor Kỹ năng)
          </h3>
          <p className="mb-4 text-xs text-slate-600">
            Duyệt `CURSOR` qua `JOB_SKILL` + `SKILL`, kết hợp kinh nghiệm & mức lương kỳ vọng (0..100đ)
          </p>
          <div className="space-y-3">
            <select
              value={selectedCandidateId}
              onChange={(e) => setSelectedCandidateId(Number(e.target.value))}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            >
              {lookups.candidates.map((c) => (
                <option key={c.CandidateID} value={c.CandidateID}>
                  #{c.CandidateID} — {c.FullName} ({c.Expected_Position})
                </option>
              ))}
            </select>
            <select
              value={selectedJobId}
              onChange={(e) => setSelectedJobId(Number(e.target.value))}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            >
              {jobs.map((j) => (
                <option key={j.JobID} value={j.JobID}>
                  #{j.JobID} — {j.Title} ({j.Company_Name})
                </option>
              ))}
            </select>
            <button
              type="button"
              onClick={() => void handleRunMatchScore()}
              className="rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
            >
              Chấm điểm độ phù hợp
            </button>
            {matchScore !== null && (
              <div className="rounded-lg bg-emerald-50 p-3 text-sm font-bold text-emerald-900">
                Điểm độ khớp hồ sơ: {matchScore} / 100 điểm
              </div>
            )}
          </div>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
          <h3 className="text-base font-bold text-emerald-900">
            Hàm 2.4.2 — `fn_CalculateResumeExperienceMonths` (Cursor Gộp tháng trùng)
          </h3>
          <p className="mb-4 text-xs text-slate-600">
            Duyệt `CURSOR` trên `WORK_EXPERIENCE` gộp khoảng thời gian chồng lấp (Interval Merging)
          </p>
          <div className="space-y-3">
            <select
              value={selectedResumeId}
              onChange={(e) => setSelectedResumeId(Number(e.target.value))}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            >
              {lookups.resumes.map((r) => (
                <option key={r.ResumeID} value={r.ResumeID}>
                  Resume #{r.ResumeID} — {r.Title}
                </option>
              ))}
            </select>
            <button
              type="button"
              onClick={() => void handleRunResumeExperience()}
              className="rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
            >
              Tính tổng tháng kinh nghiệm thực tế
            </button>
            {expResult !== null && (
              <div className="rounded-lg bg-emerald-50 p-3 text-sm font-bold text-emerald-900">
                Kết quả gộp không trùng: {expResult.months} tháng (~{expResult.years} năm)
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
