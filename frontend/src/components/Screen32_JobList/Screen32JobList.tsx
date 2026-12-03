// Màn hình 3.2: Danh sách tin tuyển dụng, tìm kiếm/lọc/sắp xếp & sửa/xóa trực tiếp (Phụ trách: Nhật Minh - 2452764)
import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type { JobPostingRow, LookupsResponse } from '../../types/recruitment';

interface Screen32Props {
  lookups: LookupsResponse;
  refreshTrigger: number;
  onCreateNewJob: () => void;
  onSelectEditJob: (jobId: number) => void;
  onDeletedFromList: () => void;
}

export function Screen32JobList({
  lookups,
  refreshTrigger,
  onCreateNewJob,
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
    if (minSalary !== '' && minSalary < 0) {
      setFeedback({ type: 'error', text: 'Mức lương tối thiểu tìm kiếm không được nhỏ hơn 0.' });
      return;
    }
    void fetchJobs();
  };

  const handleResetFilters = () => {
    setKeyword('');
    setCategoryId('');
    setLocation('');
    setJobLevel('');
    setEmploymentType('');
    setMinSalary('');
    setStatus('ALL');
    setSortBy('newest');
    setFeedback(null);
  };

  const handleDeleteRow = async (job: JobPostingRow) => {
    if (!window.confirm(`Xác nhận xóa tin #${job.JobID} ("${job.Title}")?`)) return;
    setFeedback(null);
    try {
      await api.deleteJob(job.JobID, actingEmployerId);
      setFeedback({
        type: 'success',
        text: `Đã xóa tin #${job.JobID} ("${job.Title}").`,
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
    return `${minM} - ${maxM} triệu`;
  };

  return (
    <div className="space-y-4 rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
        <div className="flex flex-wrap items-center gap-3">
          <h2 className="text-lg font-bold text-emerald-900">Danh sách tin tuyển dụng</h2>
          <button
            type="button"
            onClick={onCreateNewJob}
            className="rounded-lg bg-emerald-700 px-3 py-1.5 text-xs font-semibold text-white hover:bg-emerald-800"
          >
            + Đăng tin mới
          </button>
        </div>
        <div className="flex items-center gap-2 text-xs">
          <span className="font-semibold text-slate-600">Tài khoản HR đang chọn:</span>
          <select
            value={actingEmployerId}
            onChange={(e) => setActingEmployerId(Number(e.target.value))}
            className="rounded-lg border border-slate-300 px-2.5 py-1.5 text-xs"
          >
            {lookups.employers.map((emp) => (
              <option key={emp.EmployerID} value={emp.EmployerID}>
                {emp.FullName} ({emp.Company_Name})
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
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Từ khóa</label>
          <input
            type="text"
            value={keyword}
            onChange={(e) => setKeyword(e.target.value)}
            placeholder="Từ khóa công việc, công ty..."
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Danh mục</label>
          <select
            value={categoryId}
            onChange={(e) => setCategoryId(e.target.value === '' ? '' : Number(e.target.value))}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="">Tất cả danh mục</option>
            {lookups.categories.map((cat) => (
              <option key={cat.CategoryID} value={cat.CategoryID}>
                {cat.Level > 1 ? '↳ ' : ''}
                {cat.CategoryName}
              </option>
            ))}
          </select>
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Khu vực</label>
          <input
            type="text"
            value={location}
            onChange={(e) => setLocation(e.target.value)}
            placeholder="Khu vực (TP.HCM, Hà Nội...)"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Lương tối thiểu (VND)</label>
          <input
            type="number"
            value={minSalary}
            onChange={(e) => setMinSalary(e.target.value === '' ? '' : Number(e.target.value))}
            placeholder="Lương tối thiểu (VND)"
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          />
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Cấp bậc</label>
          <select
            value={jobLevel}
            onChange={(e) => setJobLevel(e.target.value)}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="">Mọi cấp bậc</option>
            <option value="Intern">Intern</option>
            <option value="Fresher">Fresher</option>
            <option value="Junior">Junior</option>
            <option value="Mid-level">Mid-level</option>
            <option value="Senior">Senior</option>
            <option value="Leader">Leader</option>
            <option value="Manager">Manager</option>
            <option value="Director">Director</option>
          </select>
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Loại hình</label>
          <select
            value={employmentType}
            onChange={(e) => setEmploymentType(e.target.value)}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="">Mọi loại hình</option>
            <option value="Full-time">Full-time</option>
            <option value="Part-time">Part-time</option>
            <option value="Internship">Internship</option>
            <option value="Contract">Contract</option>
            <option value="Freelance">Freelance</option>
          </select>
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Trạng thái</label>
          <select
            value={status}
            onChange={(e) => setStatus(e.target.value)}
            className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
          >
            <option value="ALL">Mọi trạng thái</option>
            <option value="Active">Active</option>
            <option value="Draft">Draft</option>
            <option value="Paused">Paused</option>
            <option value="Closed">Closed</option>
            <option value="Expired">Expired</option>
          </select>
        </div>
        <div className="flex flex-col gap-1">
          <label className="text-xs font-semibold text-slate-600">Sắp xếp</label>
          <div className="flex gap-2">
            <select
              value={sortBy}
              onChange={(e) => setSortBy(e.target.value)}
              className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm"
            >
              <option value="newest">Mới nhất</option>
              <option value="salary_desc">Lương giảm dần</option>
              <option value="salary_asc">Lương tăng dần</option>
              <option value="applicants_desc">Nhiều ứng viên nhất</option>
            </select>
            <button
              type="submit"
              className="shrink-0 rounded-lg bg-emerald-700 px-3.5 py-2 text-sm font-semibold text-white hover:bg-emerald-800"
            >
              Tìm
            </button>
            <button
              type="button"
              onClick={handleResetFilters}
              className="shrink-0 rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-100"
            >
              Đặt lại
            </button>
          </div>
        </div>
      </form>

      <div className="text-xs font-medium text-slate-500">
        Hiển thị {jobs.length} tin tuyển dụng
      </div>

      <div className="overflow-x-auto">
        <table className="w-full border-collapse text-left text-sm">
          <thead>
            <tr className="border-b border-slate-200 bg-slate-100 text-xs uppercase text-slate-700">
              <th className="px-3 py-2.5">Mã</th>
              <th className="px-3 py-2.5">Vị trí, Công ty & Kỹ năng</th>
              <th className="px-3 py-2.5">Cấp bậc</th>
              <th className="px-3 py-2.5">Mức lương</th>
              <th className="px-3 py-2.5">Trạng thái</th>
              <th className="px-3 py-2.5 text-center">Ứng viên</th>
              <th className="px-3 py-2.5 text-right">Thao tác</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {loading ? (
              <tr>
                <td colSpan={7} className="px-3 py-6 text-center text-slate-500">
                  Đang tải danh sách...
                </td>
              </tr>
            ) : jobs.length === 0 ? (
              <tr>
                <td colSpan={7} className="px-3 py-6 text-center text-slate-500">
                  Không có tin tuyển dụng phù hợp.
                </td>
              </tr>
            ) : (
              jobs.map((job) => (
                <tr key={job.JobID} className="hover:bg-slate-50">
                  <td className="px-3 py-3 font-mono font-semibold text-slate-700">#{job.JobID}</td>
                  <td className="px-3 py-3">
                    <div className="font-semibold text-slate-900">{job.Title}</div>
                    <div className="text-xs text-slate-600">
                      {job.Company_Name} • {job.Work_Address}
                    </div>
                    {(job.Categories || job.RequiredSkills) && (
                      <div className="mt-1 text-xs text-emerald-700">
                        {job.Categories ? `Danh mục: ${job.Categories}` : ''}
                        {job.Categories && job.RequiredSkills ? ' | ' : ''}
                        {job.RequiredSkills ? `Kỹ năng: ${job.RequiredSkills}` : ''}
                      </div>
                    )}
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
