// Thống kê tuyển dụng & Đánh giá hồ sơ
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
      if (jobsRes.items.length > 0 && !jobsRes.items.some((j) => j.JobID === selectedJobId)) {
        setSelectedJobId(jobsRes.items[0].JobID);
      }
    } catch (err) {
      setFnError(err instanceof Error ? err.message : String(err));
    }
  }, [industryId, postedFrom, postedTo, minJobs, minApplications, sortBy, selectedJobId]);

  useEffect(() => {
    void loadAnalytics();
  }, [loadAnalytics, refreshTrigger]);

  const handleFilterAnalytics = (e: FormEvent) => {
    e.preventDefault();
    setFnError(null);
    if (minJobs < 0 || minApplications < 0) {
      setFnError('Điều kiện lọc số tin tối thiểu và số đơn tối thiểu phải >= 0.');
      return;
    }
    if (postedFrom && postedTo && postedFrom > postedTo) {
      setFnError('Ngày bắt đầu lọc phải nhỏ hơn hoặc bằng ngày kết thúc.');
      return;
    }
    void loadAnalytics();
  };

  const handleResetAnalytics = () => {
    setIndustryId('');
    setPostedFrom('');
    setPostedTo('');
    setMinJobs(1);
    setMinApplications(0);
    setSortBy('total_applications');
    setFnError(null);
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

      <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="mb-4 border-b border-slate-100 pb-4">
          <h2 className="text-lg font-bold text-slate-900">Thống kê tuyển dụng theo doanh nghiệp</h2>
          <p className="text-xs text-slate-500">
            Theo dõi hiệu quả tuyển dụng, số lượng hồ sơ và mức lương trung bình theo ngành
          </p>
        </div>

        <form
          onSubmit={handleFilterAnalytics}
          className="mb-5 space-y-3 rounded-xl border border-slate-200/80 bg-slate-50 p-4"
        >
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 lg:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Lĩnh vực</label>
              <select
                value={industryId}
                onChange={(e) => setIndustryId(e.target.value === '' ? '' : Number(e.target.value))}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                <option value="">Tất cả ngành nghề</option>
                {lookups.industries.map((ind) => (
                  <option key={ind.IndustryID} value={ind.IndustryID}>
                    {ind.IndustryName} ({ind.JobCount})
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Đăng từ ngày</label>
              <input
                type="date"
                value={postedFrom}
                onChange={(e) => setPostedFrom(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Đến ngày</label>
              <input
                type="date"
                value={postedTo}
                onChange={(e) => setPostedTo(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Số tin tối thiểu</label>
              <input
                type="number"
                min={0}
                value={minJobs}
                onChange={(e) => setMinJobs(Number(e.target.value))}
                placeholder="Số tin tối thiểu"
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Số đơn tối thiểu</label>
              <input
                type="number"
                min={0}
                value={minApplications}
                onChange={(e) => setMinApplications(Number(e.target.value))}
                placeholder="Số đơn tối thiểu"
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Sắp xếp</label>
              <select
                value={sortBy}
                onChange={(e) => setSortBy(e.target.value)}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                <option value="total_applications">Tổng đơn giảm dần</option>
                <option value="avg_salary">Lương TB giảm dần</option>
                <option value="total_jobs">Số tin kỳ lọc giảm dần</option>
                <option value="open_positions">Tin đang mở giảm dần</option>
                <option value="followers">Lượt theo dõi giảm dần</option>
              </select>
            </div>
          </div>

          <div className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-200/70 pt-3">
            <span className="text-xs font-medium text-slate-500">
              Hiển thị {rows.length} doanh nghiệp
            </span>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={handleResetAnalytics}
                className="rounded-lg border border-slate-300 bg-white px-3.5 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-100"
              >
                Đặt lại
              </button>
              <button
                type="submit"
                className="rounded-lg bg-emerald-700 px-4 py-2 text-xs font-semibold text-white shadow-sm hover:bg-emerald-800"
              >
                Áp dụng bộ lọc
              </button>
            </div>
          </div>
        </form>

        <div className="overflow-x-auto rounded-lg border border-slate-200">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wide text-slate-600">
                <th className="px-3.5 py-3">Công ty</th>
                <th className="px-3.5 py-3">Lĩnh vực</th>
                <th className="px-3.5 py-3 text-center">Tin đang mở</th>
                <th className="px-3.5 py-3 text-center">Tổng tin kỳ lọc</th>
                <th className="px-3.5 py-3 text-center">Tổng đơn</th>
                <th className="px-3.5 py-3 text-center">Offer / Nhận việc</th>
                <th className="px-3.5 py-3 text-right">Lương trần TB</th>
                <th className="px-3.5 py-3 text-right">Lương cao nhất</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {rows.length === 0 ? (
                <tr>
                  <td colSpan={8} className="px-4 py-8 text-center text-slate-500">
                    Không có doanh nghiệp nào thỏa điều kiện lọc.
                  </td>
                </tr>
              ) : (
                rows.map((r) => (
                  <tr key={r.CompanyID} className="transition hover:bg-slate-50/80">
                    <td className="px-3.5 py-3 font-semibold text-slate-900">
                      {r.Company_Name}{' '}
                      <span className="text-xs font-normal text-slate-500">({r.City})</span>
                    </td>
                    <td className="px-3.5 py-3 text-slate-700">{r.MainIndustry}</td>
                    <td className="px-3.5 py-3 text-center font-semibold text-emerald-700">
                      {r.Open_Positions}
                    </td>
                    <td className="px-3.5 py-3 text-center">{r.TotalJobsInPeriod}</td>
                    <td className="px-3.5 py-3 text-center font-semibold">{r.TotalApplications}</td>
                    <td className="px-3.5 py-3 text-center">{r.OfferedOrAcceptedCount}</td>
                    <td className="px-3.5 py-3 text-right">
                      {(r.AvgMaxSalary / 1_000_000).toFixed(1)} triệu
                    </td>
                    <td className="px-3.5 py-3 text-right font-semibold text-emerald-700">
                      {(r.HighestMaxSalary / 1_000_000).toFixed(1)} triệu
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>

      <div className="grid grid-cols-1 gap-6 md:grid-cols-2">
        <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
          <div className="mb-4 border-b border-slate-100 pb-3">
            <h3 className="text-base font-bold text-slate-900">
              Đánh giá mức độ phù hợp Ứng viên &mdash; Công việc
            </h3>
            <p className="text-xs text-slate-500">
              Chấm điểm dựa trên kỹ năng yêu cầu, kinh nghiệm và kỳ vọng lương (thang 100)
            </p>
          </div>
          <div className="space-y-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Ứng viên</label>
              <select
                value={selectedCandidateId}
                onChange={(e) => setSelectedCandidateId(Number(e.target.value))}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                {lookups.candidates.map((c) => (
                  <option key={c.CandidateID} value={c.CandidateID}>
                    {c.FullName} &mdash; {c.Expected_Position}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Tin tuyển dụng</label>
              <select
                value={selectedJobId}
                onChange={(e) => setSelectedJobId(Number(e.target.value))}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                {jobs.map((j) => (
                  <option key={j.JobID} value={j.JobID}>
                    #{j.JobID} &mdash; {j.Title} ({j.Company_Name})
                  </option>
                ))}
              </select>
            </div>
            <button
              type="button"
              onClick={() => void handleRunMatchScore()}
              className="rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-emerald-800"
            >
              Tính điểm phù hợp
            </button>
            {matchScore !== null && (
              <div className="space-y-2 rounded-xl border border-emerald-200 bg-emerald-50 p-4">
                <div className="flex items-center justify-between text-sm font-bold text-emerald-900">
                  <span>Độ phù hợp:</span>
                  <span>{matchScore} / 100 điểm</span>
                </div>
                <div className="h-2 w-full overflow-hidden rounded-full bg-emerald-200">
                  <div
                    className="h-full rounded-full bg-emerald-600 transition-all"
                    style={{ width: `${Math.min(Math.max(matchScore, 0), 100)}%` }}
                  />
                </div>
              </div>
            )}
          </div>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
          <div className="mb-4 border-b border-slate-100 pb-3">
            <h3 className="text-base font-bold text-slate-900">
              Tính kinh nghiệm thực tế theo hồ sơ CV
            </h3>
            <p className="text-xs text-slate-500">
              Tổng hợp toàn bộ quá trình công tác trong CV và tự động gộp khoảng thời gian chồng lấp
            </p>
          </div>
          <div className="space-y-3">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Hồ sơ CV</label>
              <select
                value={selectedResumeId}
                onChange={(e) => setSelectedResumeId(Number(e.target.value))}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                {lookups.resumes.map((r) => (
                  <option key={r.ResumeID} value={r.ResumeID}>
                    CV #{r.ResumeID} &mdash; {r.Title}
                  </option>
                ))}
              </select>
            </div>
            <button
              type="button"
              onClick={() => void handleRunResumeExperience()}
              className="rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-emerald-800"
            >
              Tính số tháng kinh nghiệm
            </button>
            {expResult !== null && (
              <div className="rounded-xl border border-emerald-200 bg-emerald-50 p-4 text-sm font-bold text-emerald-900">
                Tổng thời gian: {expResult.months} tháng (~{expResult.years} năm)
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
