// Danh sách tin tuyển dụng, tìm kiếm/lọc/sắp xếp & sửa/xóa trực tiếp
import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type { JobPostingRow, JobStatus, LookupsResponse } from '../../types/recruitment';

interface Screen32Props {
  lookups: LookupsResponse;
  refreshTrigger: number;
  onCreateNewJob: () => void;
  onSelectEditJob: (jobId: number) => void;
  onDeletedFromList: () => void;
}

const STATUS_BADGE_MAP: Record<JobStatus, string> = {
  Active: 'bg-emerald-50 text-emerald-700 ring-1 ring-emerald-600/20',
  Draft: 'bg-slate-100 text-slate-700 ring-1 ring-slate-500/20',
  Paused: 'bg-amber-50 text-amber-700 ring-1 ring-amber-600/20',
  Closed: 'bg-rose-50 text-rose-700 ring-1 ring-rose-600/20',
  Expired: 'bg-zinc-100 text-zinc-600 ring-1 ring-zinc-500/20',
};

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
  const [confirmDeleteId, setConfirmDeleteId] = useState<number | null>(null);
  const [feedback, setFeedback] = useState<{ type: 'error' | 'success'; text: string } | null>(null);

  const fetchJobs = useCallback(async () => {
    if (minSalary !== '' && minSalary < 0) {
      setFeedback({
        type: 'error',
        text: 'Mức lương tối thiểu tìm kiếm không được nhỏ hơn 0.',
      });
      return;
    }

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
    setConfirmDeleteId(null);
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
    setConfirmDeleteId(null);
  };

  const handleDeleteRow = async (job: JobPostingRow) => {
    setFeedback(null);
    setConfirmDeleteId(null);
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
    const base = `${minM} - ${maxM} triệu`;
    return job.IsNegotiable === 1 ? `${base} (Thỏa thuận)` : base;
  };

  const activeJobsCount = jobs.filter((j) => j.Status === 'Active').length;
  const totalApplicants = jobs.reduce((acc, j) => acc + (j.Applicant_Count || 0), 0);

  return (
    <div className="space-y-5">
      <div className="grid grid-cols-2 gap-3 md:grid-cols-4">
        <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
          <div className="text-xs font-medium text-slate-500">Tin phù hợp</div>
          <div className="mt-1 text-2xl font-bold text-slate-900">{jobs.length}</div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
          <div className="text-xs font-medium text-slate-500">Đang tuyển (Active)</div>
          <div className="mt-1 text-2xl font-bold text-emerald-700">{activeJobsCount}</div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
          <div className="text-xs font-medium text-slate-500">Doanh nghiệp đối tác</div>
          <div className="mt-1 text-2xl font-bold text-slate-900">{lookups.companies.length}</div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 shadow-sm">
          <div className="text-xs font-medium text-slate-500">Tổng lượt ứng tuyển</div>
          <div className="mt-1 text-2xl font-bold text-slate-900">{totalApplicants}</div>
        </div>
      </div>

      <div className="space-y-4 rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
          <div className="flex flex-wrap items-center gap-3">
            <div>
              <h2 className="text-lg font-bold text-slate-900">Danh sách tin tuyển dụng</h2>
              <p className="text-xs text-slate-500">
                Tìm kiếm, lọc đa tiêu chí và quản lý tin đăng trực tiếp
              </p>
            </div>
            <button
              type="button"
              onClick={onCreateNewJob}
              className="rounded-lg bg-emerald-700 px-3.5 py-2 text-xs font-semibold text-white shadow-sm hover:bg-emerald-800"
            >
              + Đăng tin mới
            </button>
          </div>
          <div className="flex items-center gap-2 text-xs">
            <label className="font-semibold text-slate-600">Tài khoản HR:</label>
            <select
              value={actingEmployerId}
              onChange={(e) => setActingEmployerId(Number(e.target.value))}
              className="rounded-lg border border-slate-300 bg-white px-2.5 py-1.5 text-xs font-medium text-slate-800"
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

        <form onSubmit={handleSearch} className="space-y-3 rounded-xl border border-slate-200/80 bg-slate-50 p-4">
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 md:grid-cols-4">
            <div className="flex flex-col gap-1">
              <label className="text-xs font-semibold text-slate-600">Từ khóa</label>
              <input
                type="text"
                value={keyword}
                onChange={(e) => setKeyword(e.target.value)}
                placeholder="Tên vị trí, công ty, kỹ năng..."
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div className="flex flex-col gap-1">
              <label className="text-xs font-semibold text-slate-600">Danh mục</label>
              <select
                value={categoryId}
                onChange={(e) => setCategoryId(e.target.value === '' ? '' : Number(e.target.value))}
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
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
                placeholder="TP. Hồ Chí Minh, Hà Nội..."
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div className="flex flex-col gap-1">
              <label className="text-xs font-semibold text-slate-600">Lương tối thiểu (VND)</label>
              <input
                type="number"
                min={0}
                value={minSalary}
                onChange={(e) => setMinSalary(e.target.value === '' ? '' : Number(e.target.value))}
                placeholder="Ví dụ: 15000000"
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              />
            </div>
            <div className="flex flex-col gap-1">
              <label className="text-xs font-semibold text-slate-600">Cấp bậc</label>
              <select
                value={jobLevel}
                onChange={(e) => setJobLevel(e.target.value)}
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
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
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                <option value="">Mọi loại hình</option>
                <option value="Full-time">Full-time</option>
                <option value="Part-time">Part-time</option>
                <option value="Contract">Contract</option>
                <option value="Internship">Internship</option>
                <option value="Freelance">Freelance</option>
              </select>
            </div>
            <div className="flex flex-col gap-1">
              <label className="text-xs font-semibold text-slate-600">Trạng thái</label>
              <select
                value={status}
                onChange={(e) => setStatus(e.target.value)}
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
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
              <select
                value={sortBy}
                onChange={(e) => setSortBy(e.target.value)}
                className="rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                <option value="newest">Mới nhất</option>
                <option value="salary_desc">Lương giảm dần</option>
                <option value="salary_asc">Lương tăng dần</option>
                <option value="applicants_desc">Nhiều ứng viên nhất</option>
              </select>
            </div>
          </div>

          <div className="flex flex-wrap items-center justify-between gap-2 border-t border-slate-200/70 pt-3">
            <span className="text-xs font-medium text-slate-500">
              Hiển thị {jobs.length} tin tuyển dụng
            </span>
            <div className="flex gap-2">
              <button
                type="button"
                onClick={handleResetFilters}
                className="rounded-lg border border-slate-300 bg-white px-3.5 py-2 text-xs font-semibold text-slate-700 hover:bg-slate-100"
              >
                Đặt lại
              </button>
              <button
                type="submit"
                className="rounded-lg bg-emerald-700 px-4 py-2 text-xs font-semibold text-white shadow-sm hover:bg-emerald-800"
              >
                Tìm kiếm
              </button>
            </div>
          </div>
        </form>

        <div className="overflow-x-auto rounded-lg border border-slate-200">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wide text-slate-600">
                <th className="px-3.5 py-3">Mã</th>
                <th className="px-3.5 py-3">Vị trí, Công ty &amp; Kỹ năng</th>
                <th className="px-3.5 py-3">Cấp bậc &amp; Loại hình</th>
                <th className="px-3.5 py-3">Mức lương</th>
                <th className="px-3.5 py-3">Trạng thái</th>
                <th className="px-3.5 py-3 text-center">Ứng viên</th>
                <th className="px-3.5 py-3 text-right">Thao tác</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {loading ? (
                <tr>
                  <td colSpan={7} className="px-4 py-8 text-center text-slate-500">
                    Đang tải danh sách...
                  </td>
                </tr>
              ) : jobs.length === 0 ? (
                <tr>
                  <td colSpan={7} className="px-4 py-8 text-center text-slate-500">
                    Không có tin tuyển dụng phù hợp.
                  </td>
                </tr>
              ) : (
                jobs.map((job) => (
                  <tr key={job.JobID} className="align-top transition hover:bg-slate-50/80">
                    <td className="px-3.5 py-3.5 font-mono text-xs font-semibold text-slate-500">
                      #{job.JobID}
                    </td>
                    <td className="px-3.5 py-3.5">
                      <div className="font-semibold text-slate-900">{job.Title}</div>
                      <div className="mt-0.5 text-xs text-slate-600">
                        <span className="font-medium text-slate-700">{job.Company_Name}</span>{' '}
                        <span className="text-slate-400">({job.CompanyVerifiedStatus})</span> &bull;{' '}
                        {job.Work_Address}
                      </div>
                      {(job.Categories || job.RequiredSkills) && (
                        <div className="mt-1 text-xs text-emerald-700">
                          {job.Categories ? `Danh mục: ${job.Categories}` : ''}
                          {job.Categories && job.RequiredSkills ? ' · ' : ''}
                          {job.RequiredSkills ? `Kỹ năng: ${job.RequiredSkills}` : ''}
                        </div>
                      )}
                      <div className="mt-0.5 text-[11px] text-slate-400">
                        Ngày đăng: {new Date(job.Posted_Date).toLocaleDateString('vi-VN')}
                        {job.WorkingHours ? ` • ${job.WorkingHours}` : ''}
                      </div>
                    </td>
                    <td className="px-3.5 py-3.5 text-xs">
                      <span className="font-semibold text-slate-800">{job.JobLevel}</span>
                      <div className="text-slate-500">{job.EmploymentType}</div>
                    </td>
                    <td className="px-3.5 py-3.5 font-semibold text-emerald-700">
                      {formatSalary(job)}
                    </td>
                    <td className="px-3.5 py-3.5">
                      <span
                        className={`inline-flex rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                          STATUS_BADGE_MAP[job.Status] ?? 'bg-slate-100 text-slate-700'
                        }`}
                      >
                        {job.Status}
                      </span>
                    </td>
                    <td className="px-3.5 py-3.5 text-center font-semibold text-slate-800">
                      {job.Applicant_Count}
                    </td>
                    <td className="px-3.5 py-3.5 text-right">
                      {confirmDeleteId === job.JobID ? (
                        <div className="inline-flex items-center gap-1.5">
                          <button
                            type="button"
                            onClick={() => void handleDeleteRow(job)}
                            className="rounded-lg bg-rose-600 px-2.5 py-1 text-xs font-semibold text-white hover:bg-rose-700"
                          >
                            Xác nhận xóa
                          </button>
                          <button
                            type="button"
                            onClick={() => setConfirmDeleteId(null)}
                            className="rounded-lg border border-slate-300 bg-white px-2.5 py-1 text-xs font-medium text-slate-600 hover:bg-slate-100"
                          >
                            Hủy
                          </button>
                        </div>
                      ) : (
                        <div className="inline-flex gap-2">
                          <button
                            type="button"
                            onClick={() => onSelectEditJob(job.JobID)}
                            className="rounded-lg border border-emerald-600 px-3 py-1 text-xs font-semibold text-emerald-700 hover:bg-emerald-50"
                          >
                            Sửa
                          </button>
                          <button
                            type="button"
                            onClick={() => setConfirmDeleteId(job.JobID)}
                            className="rounded-lg border border-rose-600 px-3 py-1 text-xs font-semibold text-rose-700 hover:bg-rose-50"
                          >
                            Xóa
                          </button>
                        </div>
                      )}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
