/**
 * MÀN HÌNH 3.2 — DANH SÁCH TIN TUYỂN DỤNG + TÌM KIẾM / LỌC / SẮP XẾP + SỬA / XÓA TRỰC TIẾP
 * Thành viên phụ trách chính: Phạm Nguyễn Nhật Minh (MSSV: 2452764)
 * Ranh giới file (CONTRIBUTING.md): frontend/src/components/Screen32_JobList/
 */
import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type { JobPostingRow, LookupsResponse } from '../../types/recruitment';

interface Screen32Props {
  lookups: LookupsResponse;
  refreshTrigger: number;
  onSelectEditJob: (jobId: number) => void;
  onDeletedFromList: () => void;
}

export function Screen32JobList({
  lookups,
  refreshTrigger,
  onSelectEditJob,
  onDeletedFromList,
}: Screen32Props) {
  const [keyword, setKeyword] = useState('');
  const [categoryId, setCategoryId] = useState<number | ''>('');
  const [location, setLocation] = useState('');
  const [jobLevel, setJobLevel] = useState('');
  const [employmentType, setEmploymentType] = useState('');
  const [minSalary, setMinSalary] = useState<number | ''>('');
  const [status, setStatus] = useState('ALL');
  const [sortBy, setSortBy] = useState('newest');
  const [actingEmployerId, setActingEmployerId] = useState<number>(
    lookups.employers[0]?.EmployerID ?? 7,
  );

  const [jobs, setJobs] = useState<JobPostingRow[]>([]);
  const [loading, setLoading] = useState(false);
  const [feedback, setFeedback] = useState<{ type: 'error' | 'success'; text: string } | null>(null);

  const fetchJobs = useCallback(async () => {
    setLoading(true);
    try {
      const res = await api.searchJobs({
        keyword,
        category_id: categoryId,
        location,
        job_level: jobLevel,
        employment_type: employmentType,
        min_salary: minSalary,
        status,
        sort_by: sortBy,
      });
      setJobs(res.items);
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    } finally {
      setLoading(false);
    }
  }, [keyword, categoryId, location, jobLevel, employmentType, minSalary, status, sortBy]);

  useEffect(() => {
    void fetchJobs();
  }, [fetchJobs, refreshTrigger]);

  const handleSearch = (e: FormEvent) => {
    e.preventDefault();
    setFeedback(null);
    void fetchJobs();
  };

  const handleDeleteRow = async (job: JobPostingRow) => {
    setFeedback(null);
    try {
      await api.deleteJob(job.JobID, actingEmployerId);
      setFeedback({
        type: 'success',
        text: `Đã xóa thành công JobID #${job.JobID} ("${job.Title}") qua sp_DeleteJobPosting.`,
      });
      onDeletedFromList();
      void fetchJobs();
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    }
  };

  const formatSalary = (job: JobPostingRow) => {
    if (job.IsNegotiable === 1 && !job.SalaryMax) return 'Thỏa thuận';
    const minM = job.SalaryMin ? (job.SalaryMin / 1_000_000).toFixed(0) : '0';
    const maxM = job.SalaryMax ? (job.SalaryMax / 1_000_000).toFixed(0) : '?';
    return `${minM} - ${maxM} triệu VND`;
  };

  return (
    <div className="space-y-4 rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
        <div>
          <h2 className="text-lg font-bold text-emerald-900">
            Màn hình 3.2 — Danh sách Việc làm (`sp_SearchJobPostings`) & Sửa / Xóa Trực tiếp
          </h2>
          <p className="text-sm text-slate-600">
            Tìm kiếm, lọc theo `WHERE`, sắp xếp `ORDER BY` và thao tác Sửa / Xóa ngay trên từng dòng
          </p>
        </div>
        <div className="flex items-center gap-2 text-xs">
          <span className="font-semibold text-slate-600">Employer thực hiện Xóa nhanh:</span>
          <select
            value={actingEmployerId}
            onChange={(e) => setActingEmployerId(Number(e.target.value))}
            className="rounded-lg border border-slate-300 px-2.5 py-1.5 text-xs"
          >
            {lookups.employers.map((emp) => (
              <option key={emp.EmployerID} value={emp.EmployerID}>
                #{emp.EmployerID} {emp.FullName} ({emp.Company_Name})
              </option>
            ))}
          </select>
        </div>
      </div>

      {feedback && (
        <div
          className={`rounded-lg border p-3 text-sm font-medium ${
            feedback.type === 'error'
              ? 'border-red-200 bg-red-50 text-red-800'
              : 'border-emerald-200 bg-emerald-50 text-emerald-800'
          }`}
        >
          {feedback.text}
        </div>
      )}

      <form onSubmit={handleSearch} className="grid grid-cols-1 gap-3 rounded-lg bg-slate-50 p-4 md:grid-cols-4">
        <input
          type="text"
          value={keyword}
          onChange={(e) => setKeyword(e.target.value)}
          placeholder="Từ khóa (Title / Công ty / Mô tả)..."
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        />
        <select
          value={categoryId}
          onChange={(e) => setCategoryId(e.target.value === '' ? '' : Number(e.target.value))}
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        >
          <option value="">-- Tất cả Danh mục --</option>
          {lookups.categories.map((cat) => (
            <option key={cat.CategoryID} value={cat.CategoryID}>
              {cat.CategoryName}
            </option>
          ))}
        </select>
        <input
          type="text"
          value={location}
          onChange={(e) => setLocation(e.target.value)}
          placeholder="Địa điểm (TP. Hồ Chí Minh / Hà Nội)..."
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        />
        <input
          type="number"
          value={minSalary}
          onChange={(e) => setMinSalary(e.target.value === '' ? '' : Number(e.target.value))}
          placeholder="Lương tối thiểu (VND)..."
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        />
        <select
          value={jobLevel}
          onChange={(e) => setJobLevel(e.target.value)}
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        >
          <option value="">-- Mọi Cấp bậc --</option>
          <option value="Intern">Intern</option>
          <option value="Fresher">Fresher</option>
          <option value="Junior">Junior</option>
          <option value="Mid-level">Mid-level</option>
          <option value="Senior">Senior</option>
          <option value="Manager">Manager</option>
        </select>
        <select
          value={employmentType}
          onChange={(e) => setEmploymentType(e.target.value)}
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        >
          <option value="">-- Mọi Loại hình --</option>
          <option value="Full-time">Full-time</option>
          <option value="Part-time">Part-time</option>
          <option value="Internship">Internship</option>
          <option value="Contract">Contract</option>
        </select>
        <select
          value={status}
          onChange={(e) => setStatus(e.target.value)}
          className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
        >
          <option value="ALL">Mọi Trạng thái (ALL)</option>
          <option value="Active">Active</option>
          <option value="Draft">Draft</option>
          <option value="Paused">Paused</option>
          <option value="Closed">Closed</option>
        </select>
        <div className="flex gap-2">
          <select
            value={sortBy}
            onChange={(e) => setSortBy(e.target.value)}
            className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="newest">Mới nhất</option>
            <option value="salary_desc">Lương giảm dần</option>
            <option value="salary_asc">Lương tăng dần</option>
            <option value="applicants_desc">Nhiều đơn nhất</option>
          </select>
          <button
            type="submit"
            className="shrink-0 rounded-lg bg-emerald-700 px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
          >
            Lọc
          </button>
        </div>
      </form>

      <div className="overflow-x-auto">
        <table className="w-full border-collapse text-left text-sm">
          <thead>
            <tr className="border-b border-slate-200 bg-slate-100 text-xs uppercase text-slate-700">
              <th className="px-3 py-2.5">ID</th>
              <th className="px-3 py-2.5">Tin tuyển dụng & Công ty</th>
              <th className="px-3 py-2.5">Cấp bậc / Loại</th>
              <th className="px-3 py-2.5">Mức lương</th>
              <th className="px-3 py-2.5">Trạng thái</th>
              <th className="px-3 py-2.5 text-center">Số đơn</th>
              <th className="px-3 py-2.5 text-right">Thao tác trực tiếp</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {loading ? (
              <tr>
                <td colSpan={7} className="px-3 py-6 text-center text-slate-500">
                  Đang truy vấn `sp_SearchJobPostings`...
                </td>
              </tr>
            ) : jobs.length === 0 ? (
              <tr>
                <td colSpan={7} className="px-3 py-6 text-center text-slate-500">
                  Không tìm thấy tin tuyển dụng phù hợp bộ lọc.
                </td>
              </tr>
            ) : (
              jobs.map((job) => (
                <tr key={job.JobID} className="hover:bg-slate-50">
                  <td className="px-3 py-3 font-mono font-semibold text-slate-700">#{job.JobID}</td>
                  <td className="px-3 py-3">
                    <div className="font-semibold text-slate-900">{job.Title}</div>
                    <div className="text-xs text-slate-600">
                      {job.Company_Name} (Employer #{job.EmployerID}) • {job.Work_Address}
                    </div>
                  </td>
                  <td className="px-3 py-3 text-xs">
                    <span className="font-medium text-slate-800">{job.JobLevel}</span>
                    <div className="text-slate-500">{job.EmploymentType}</div>
                  </td>
                  <td className="px-3 py-3 font-medium text-emerald-800">{formatSalary(job)}</td>
                  <td className="px-3 py-3">
                    <span className="rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-semibold text-slate-800">
                      {job.Status}
                    </span>
                  </td>
                  <td className="px-3 py-3 text-center font-semibold">{job.Applicant_Count}</td>
                  <td className="px-3 py-3 text-right">
                    <div className="inline-flex gap-2">
                      <button
                        type="button"
                        onClick={() => onSelectEditJob(job.JobID)}
                        className="rounded-md border border-emerald-600 px-2.5 py-1 text-xs font-semibold text-emerald-700 hover:bg-emerald-50"
                      >
                        Sửa
                      </button>
                      <button
                        type="button"
                        onClick={() => void handleDeleteRow(job)}
                        className="rounded-md border border-red-600 px-2.5 py-1 text-xs font-semibold text-red-700 hover:bg-red-50"
                      >
                        Xóa
                      </button>
                    </div>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
