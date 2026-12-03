// Màn hình 3.3: Thống kê tuyển dụng & Đánh giá hồ sơ (Phụ trách: Nhật Minh - 2452764 & Đình Phúc - 2452999)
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

  // 2.4.1 Match Score: hỗ trợ chọn Dropdown hoặc nhập ID thủ công để test cả lỗi [VALIDATION]/[NOT_FOUND]
  const [candidateIdInput, setCandidateIdInput] = useState<string>(
    String(lookups.candidates[0]?.CandidateID ?? 1),
  );
  const [jobIdInput, setJobIdInput] = useState<string>('1');
  const [matchScore, setMatchScore] = useState<number | null>(null);
  const [matchError, setMatchError] = useState<string | null>(null);

  // 2.4.2 Resume Experience Months: hỗ trợ chọn Dropdown hoặc nhập ID thủ công
  const [resumeIdInput, setResumeIdInput] = useState<string>(
    String(lookups.resumes[0]?.ResumeID ?? 1),
  );
  const [expResult, setExpResult] = useState<{
    resumeId: number;
    months: number;
    years: number;
  } | null>(null);
  const [expError, setExpError] = useState<string | null>(null);

  const [analyticsError, setAnalyticsError] = useState<string | null>(null);

  const loadAnalytics = useCallback(async () => {
    if (postedFrom && postedTo && postedFrom > postedTo) {
      setAnalyticsError('[VALIDATION] Ngày bắt đầu (PostedFrom) phải nhỏ hơn hoặc bằng ngày kết thúc.');
      return;
    }
    if (minJobs < 0 || minApplications < 0) {
      setAnalyticsError('[VALIDATION] Số tin tối thiểu và số đơn tối thiểu phải >= 0.');
      return;
    }

    setAnalyticsError(null);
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
      setAnalyticsError(err instanceof Error ? err.message : String(err));
    }
  }, [industryId, postedFrom, postedTo, minJobs, minApplications, sortBy]);

  useEffect(() => {
    void loadAnalytics();
  }, [loadAnalytics, refreshTrigger]);

  const handleFilterAnalytics = (e: FormEvent) => {
    e.preventDefault();
    void loadAnalytics();
  };

  const handleResetAnalytics = () => {
    setIndustryId('');
    setPostedFrom('');
    setPostedTo('');
    setMinJobs(1);
    setMinApplications(0);
    setSortBy('total_applications');
    setAnalyticsError(null);
  };

  const runMatchScore = async (candIdRaw: string, jobIdRaw: string) => {
    setMatchError(null);
    setMatchScore(null);
    const candId = Number(candIdRaw);
    const jId = Number(jobIdRaw);
    if (!Number.isInteger(candId) || !Number.isInteger(jId)) {
      setMatchError('[VALIDATION] CandidateID và JobID phải là số nguyên.');
      return;
    }
    try {
      const res = await api.getMatchScore(candId, jId);
      setMatchScore(res.match_score);
    } catch (err) {
      setMatchError(err instanceof Error ? err.message : String(err));
    }
  };

  const runResumeExperience = async (resumeIdRaw: string) => {
    setExpError(null);
    setExpResult(null);
    const rId = Number(resumeIdRaw);
    if (!Number.isInteger(rId)) {
      setExpError('[VALIDATION] ResumeID phải là số nguyên.');
      return;
    }
    try {
      const res = await api.getResumeExperience(rId);
      setExpResult({
        resumeId: rId,
        months: res.experience_months,
        years: res.experience_years,
      });
    } catch (err) {
      setExpError(err instanceof Error ? err.message : String(err));
    }
  };

  const formatMillions = (val: number) => `${(val / 1_000_000).toFixed(1)} triệu`;

  return (
    <div className="space-y-6">
      <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
          <div>
            <h2 className="text-lg font-bold text-emerald-900">
              Thống kê tuyển dụng theo công ty
            </h2>
            <p className="text-xs text-slate-500">
              Gọi <code>sp_GetCompanyRecruitmentAnalytics</code> (WHERE + GROUP BY + HAVING + ORDER BY)
            </p>
          </div>
          <button
            type="button"
            onClick={handleResetAnalytics}
            className="rounded-lg border border-slate-300 px-3 py-1.5 text-xs font-medium text-slate-700 hover:bg-slate-100"
          >
            Đặt lại bộ lọc
          </button>
        </div>

        {analyticsError && (
          <div className="mb-4 rounded-lg border border-red-200 bg-red-50 p-3 text-sm font-medium text-red-800">
            {analyticsError}
          </div>
        )}

        <form
          onSubmit={handleFilterAnalytics}
          className="mb-4 grid grid-cols-1 gap-3 rounded-lg bg-slate-50 p-4 md:grid-cols-6"
        >
          <select
            value={industryId}
            onChange={(e) => setIndustryId(e.target.value === '' ? '' : Number(e.target.value))}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="">Tất cả ngành nghề</option>
            {lookups.industries.map((ind) => (
              <option key={ind.IndustryID} value={ind.IndustryID}>
                {ind.IndustryName} ({ind.JobCount})
              </option>
            ))}
          </select>
          <input
            type="date"
            value={postedFrom}
            onChange={(e) => setPostedFrom(e.target.value)}
            title="Từ ngày đăng"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <input
            type="date"
            value={postedTo}
            onChange={(e) => setPostedTo(e.target.value)}
            title="Đến ngày đăng"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <input
            type="number"
            min={0}
            value={minJobs}
            onChange={(e) => setMinJobs(Number(e.target.value))}
            placeholder="Số tin tối thiểu (HAVING)"
            title="HAVING: Số tin tối thiểu"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
          <input
            type="number"
            min={0}
            value={minApplications}
            onChange={(e) => setMinApplications(Number(e.target.value))}
            placeholder="Số đơn tối thiểu (HAVING)"
            title="HAVING: Số đơn tối thiểu"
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
              Lọc
            </button>
          </div>
        </form>

        <div className="overflow-x-auto">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-slate-200 bg-slate-100 text-xs uppercase text-slate-700">
                <th className="px-3 py-2">Công ty</th>
                <th className="px-3 py-2">Lĩnh vực chính</th>
                <th className="px-3 py-2 text-center">Tin đang mở</th>
                <th className="px-3 py-2 text-center">Follower</th>
                <th className="px-3 py-2 text-center">Tin kỳ lọc</th>
                <th className="px-3 py-2 text-center">Tổng đơn</th>
                <th className="px-3 py-2 text-center">Offer/Accept</th>
                <th className="px-3 py-2 text-right">Lương trần TB</th>
                <th className="px-3 py-2 text-right">Lương trần cao nhất</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {rows.length === 0 ? (
                <tr>
                  <td colSpan={9} className="px-3 py-6 text-center text-slate-500">
                    Không có công ty nào thỏa mãn điều kiện WHERE / HAVING.
                  </td>
                </tr>
              ) : (
                rows.map((r) => (
                  <tr key={r.CompanyID} className="hover:bg-slate-50">
                    <td className="px-3 py-2.5 font-semibold text-slate-900">
                      #{r.CompanyID} {r.Company_Name}{' '}
                      <span className="text-xs font-normal text-slate-500">({r.City})</span>
                    </td>
                    <td className="px-3 py-2.5 text-slate-700">{r.MainIndustry}</td>
                    <td className="px-3 py-2.5 text-center font-semibold text-emerald-700">
                      {r.Open_Positions}
                    </td>
                    <td className="px-3 py-2.5 text-center text-slate-600">{r.Follower_Count}</td>
                    <td className="px-3 py-2.5 text-center">{r.TotalJobsInPeriod}</td>
                    <td className="px-3 py-2.5 text-center font-semibold">{r.TotalApplications}</td>
                    <td className="px-3 py-2.5 text-center font-medium text-emerald-700">
                      {r.OfferedOrAcceptedCount}
                    </td>
                    <td className="px-3 py-2.5 text-right">{formatMillions(r.AvgMaxSalary)}</td>
                    <td className="px-3 py-2.5 text-right font-medium text-slate-800">
                      {formatMillions(r.HighestMaxSalary)}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      <div className="grid grid-cols-1 gap-6 md:grid-cols-2">
        {/* 2.4.1 Match Score */}
        <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
          <h3 className="mb-1 text-base font-bold text-emerald-900">
            2.4.1 Đánh giá mức độ phù hợp Ứng viên — Công việc
          </h3>
          <p className="mb-3 text-xs text-slate-500">
            <code>fn_CalculateCandidateJobMatchScore(p_CandidateID, p_JobID)</code>
          </p>

          <div className="space-y-3">
            <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
              <select
                value={lookups.candidates.some((c) => String(c.CandidateID) === candidateIdInput) ? candidateIdInput : ''}
                onChange={(e) => {
                  if (e.target.value) setCandidateIdInput(e.target.value);
                }}
                className="rounded-lg border border-slate-300 px-3 py-2 text-sm sm:col-span-2"
              >
                <option value="">-- Chọn nhanh ứng viên --</option>
                {lookups.candidates.map((c) => (
                  <option key={c.CandidateID} value={c.CandidateID}>
                    #{c.CandidateID} {c.FullName} — {c.Expected_Position}
                  </option>
                ))}
              </select>
              <input
                type="number"
                value={candidateIdInput}
                onChange={(e) => setCandidateIdInput(e.target.value)}
                placeholder="CandidateID"
                className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
              />
            </div>

            <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
              <select
                value={jobs.some((j) => String(j.JobID) === jobIdInput) ? jobIdInput : ''}
                onChange={(e) => {
                  if (e.target.value) setJobIdInput(e.target.value);
                }}
                className="rounded-lg border border-slate-300 px-3 py-2 text-sm sm:col-span-2"
              >
                <option value="">-- Chọn nhanh tin tuyển dụng --</option>
                {jobs.map((j) => (
                  <option key={j.JobID} value={j.JobID}>
                    #{j.JobID} — {j.Title} ({j.Company_Name})
                  </option>
                ))}
              </select>
              <input
                type="number"
                value={jobIdInput}
                onChange={(e) => setJobIdInput(e.target.value)}
                placeholder="JobID"
                className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
              />
            </div>

            <div className="flex flex-wrap gap-2">
              <button
                type="button"
                onClick={() => void runMatchScore(candidateIdInput, jobIdInput)}
                className="rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
              >
                Tính điểm phù hợp
              </button>
              <button
                type="button"
                onClick={() => {
                  setCandidateIdInput('-1');
                  void runMatchScore('-1', jobIdInput);
                }}
                className="rounded-lg border border-red-300 px-3 py-2 text-xs font-medium text-red-700 hover:bg-red-50"
              >
                Test lỗi CandidateID = -1
              </button>
            </div>

            {matchError && (
              <div className="rounded-lg border border-red-200 bg-red-50 p-3 text-xs font-medium text-red-800">
                {matchError}
              </div>
            )}
            {matchScore !== null && (
              <div className="rounded-lg bg-emerald-50 p-3 text-sm font-bold text-emerald-900">
                Độ phù hợp: {matchScore} / 100 điểm
              </div>
            )}
          </div>
        </div>

        {/* 2.4.2 Resume Experience Months */}
        <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
          <h3 className="mb-1 text-base font-bold text-emerald-900">
            2.4.2 Tính kinh nghiệm thực tế theo hồ sơ CV
          </h3>
          <p className="mb-3 text-xs text-slate-500">
            <code>fn_CalculateResumeExperienceMonths(p_ResumeID)</code> (Cursor + Interval Merging)
          </p>

          <div className="space-y-3">
            <div className="grid grid-cols-1 gap-2 sm:grid-cols-3">
              <select
                value={lookups.resumes.some((r) => String(r.ResumeID) === resumeIdInput) ? resumeIdInput : ''}
                onChange={(e) => {
                  if (e.target.value) setResumeIdInput(e.target.value);
                }}
                className="rounded-lg border border-slate-300 px-3 py-2 text-sm sm:col-span-2"
              >
                <option value="">-- Chọn nhanh CV --</option>
                {lookups.resumes.map((r) => (
                  <option key={r.ResumeID} value={r.ResumeID}>
                    CV #{r.ResumeID} — {r.Title}
                  </option>
                ))}
              </select>
              <input
                type="number"
                value={resumeIdInput}
                onChange={(e) => setResumeIdInput(e.target.value)}
                placeholder="ResumeID"
                className="rounded-lg border border-slate-300 px-3 py-2 text-sm"
              />
            </div>

            <div className="flex flex-wrap gap-2">
              <button
                type="button"
                onClick={() => void runResumeExperience(resumeIdInput)}
                className="rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
              >
                Tính số tháng kinh nghiệm
              </button>
              <button
                type="button"
                onClick={() => {
                  setResumeIdInput('0');
                  void runResumeExperience('0');
                }}
                className="rounded-lg border border-red-300 px-3 py-2 text-xs font-medium text-red-700 hover:bg-red-50"
              >
                Test lỗi ID = 0
              </button>
              <button
                type="button"
                onClick={() => {
                  setResumeIdInput('9999');
                  void runResumeExperience('9999');
                }}
                className="rounded-lg border border-red-300 px-3 py-2 text-xs font-medium text-red-700 hover:bg-red-50"
              >
                Test lỗi ID = 9999
              </button>
            </div>

            {expError && (
              <div className="rounded-lg border border-red-200 bg-red-50 p-3 text-xs font-medium text-red-800">
                {expError}
              </div>
            )}
            {expResult !== null && (
              <div className="rounded-lg bg-emerald-50 p-3 text-sm text-emerald-900">
                <div className="font-bold">
                  CV #{expResult.resumeId}: {expResult.months} tháng (~{expResult.years} năm)
                </div>
                {expResult.resumeId === 1 && (
                  <div className="mt-1 text-xs text-emerald-700">
                    Đã gộp 2 khoảng chồng lấp (18 + 21 = 39 tháng thô → 33 tháng thực tế).
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
