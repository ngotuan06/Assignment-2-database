/**
 * MÀN HÌNH 3.1 — THÊM / SỬA / XÓA BẢNG `JOB_POSTING` (GỌI STORED PROCEDURES MỤC 2.1)
 * Thành viên phụ trách chính: Thân Ngô Tuấn (MSSV: 2453366)
 * Ranh giới file (CONTRIBUTING.md): frontend/src/components/Screen31_JobForm/
 */
import { useEffect, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type {
  EmploymentType,
  JobLevel,
  JobStatus,
  LookupsResponse,
} from '../../types/recruitment';

interface Screen31Props {
  lookups: LookupsResponse;
  editingJobId: number | null;
  onClearEditing: () => void;
  onSavedOrDeleted: () => void;
}

const JOB_LEVELS: JobLevel[] = [
  'Intern',
  'Fresher',
  'Junior',
  'Mid-level',
  'Senior',
  'Leader',
  'Manager',
  'Director',
];

const EMPLOYMENT_TYPES: EmploymentType[] = [
  'Full-time',
  'Part-time',
  'Contract',
  'Internship',
  'Freelance',
];

const JOB_STATUSES: JobStatus[] = ['Draft', 'Active', 'Paused', 'Closed', 'Expired'];

export function Screen31JobForm({
  lookups,
  editingJobId,
  onClearEditing,
  onSavedOrDeleted,
}: Screen31Props) {
  const [companyId, setCompanyId] = useState<number>(lookups.companies[0]?.CompanyID ?? 1);
  const [employerId, setEmployerId] = useState<number>(lookups.employers[0]?.EmployerID ?? 7);
  const [categoryId, setCategoryId] = useState<number>(lookups.categories[0]?.CategoryID ?? 1);
  const [title, setTitle] = useState('');
  const [jobLevel, setJobLevel] = useState<JobLevel>('Junior');
  const [employmentType, setEmploymentType] = useState<EmploymentType>('Full-time');
  const [status, setStatus] = useState<JobStatus>('Active');
  const [isNegotiable, setIsNegotiable] = useState(false);
  const [salaryMin, setSalaryMin] = useState('18000000');
  const [salaryMax, setSalaryMax] = useState('32000000');
  const [workAddress, setWorkAddress] = useState('');
  const [workingHours, setWorkingHours] = useState('Thứ 2 - Thứ 6 (08:30 - 17:30)');
  const [description, setDescription] = useState('');
  const [requirement, setRequirement] = useState('');

  const [submitting, setSubmitting] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);

  useEffect(() => {
    if (!editingJobId) return;
    let cancelled = false;
    setErrorMsg(null);
    setSuccessMsg(null);
    api
      .getJobDetail(editingJobId)
      .then((job) => {
        if (cancelled) return;
        setCompanyId(job.CompanyID);
        setEmployerId(job.EmployerID);
        if (job.primary_category_id) setCategoryId(job.primary_category_id);
        setTitle(job.Title);
        setJobLevel(job.JobLevel);
        setEmploymentType(job.EmploymentType);
        setStatus(job.Status);
        setIsNegotiable(job.IsNegotiable === 1);
        setSalaryMin(job.SalaryMin !== null ? String(job.SalaryMin) : '');
        setSalaryMax(job.SalaryMax !== null ? String(job.SalaryMax) : '');
        setWorkAddress(job.Work_Address);
        setWorkingHours(job.WorkingHours ?? '');
        setDescription(job.Description ?? '');
        setRequirement(job.Requirement ?? '');
      })
      .catch((err: Error) => {
        if (!cancelled) setErrorMsg(err.message);
      });
    return () => {
      cancelled = true;
    };
  }, [editingJobId]);

  const resetForm = () => {
    onClearEditing();
    setTitle('');
    setWorkAddress('');
    setDescription('');
    setRequirement('');
    setIsNegotiable(false);
    setSalaryMin('18000000');
    setSalaryMax('32000000');
    setStatus('Active');
    setErrorMsg(null);
  };

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setErrorMsg(null);
    setSuccessMsg(null);

    if (title.trim().length < 3) {
      setErrorMsg('[Client Validation] Tiêu đề tin tuyển dụng phải có ít nhất 3 ký tự.');
      return;
    }
    if (!workAddress.trim()) {
      setErrorMsg('[Client Validation] Địa điểm làm việc (Work_Address) không được để trống.');
      return;
    }

    const parsedMin = salaryMin.trim() === '' ? null : Number(salaryMin);
    const parsedMax = salaryMax.trim() === '' ? null : Number(salaryMax);

    setSubmitting(true);
    try {
      if (editingJobId) {
        const res = await api.updateJob(editingJobId, {
          employer_id: employerId,
          title,
          job_level: jobLevel,
          salary_min: parsedMin,
          salary_max: parsedMax,
          work_address: workAddress,
          is_negotiable: isNegotiable ? 1 : 0,
          employment_type: employmentType,
          working_hours: workingHours || null,
          status,
          description,
          requirement: requirement || null,
          category_id: categoryId,
        });
        setSuccessMsg(`Đã cập nhật thành công JobID #${res.job_id} qua sp_UpdateJobPosting!`);
      } else {
        const res = await api.createJob({
          company_id: companyId,
          employer_id: employerId,
          title,
          job_level: jobLevel,
          salary_min: parsedMin,
          salary_max: parsedMax,
          work_address: workAddress,
          is_negotiable: isNegotiable ? 1 : 0,
          employment_type: employmentType,
          working_hours: workingHours || null,
          status,
          description,
          requirement: requirement || null,
          category_id: categoryId,
        });
        setSuccessMsg(`Đã thêm mới thành công JobID #${res.job_id} qua sp_InsertJobPosting!`);
        resetForm();
      }
      onSavedOrDeleted();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : String(err));
    } finally {
      setSubmitting(false);
    }
  };

  const handleDeleteCurrent = async () => {
    if (!editingJobId) return;
    setErrorMsg(null);
    setSuccessMsg(null);
    setSubmitting(true);
    try {
      const res = await api.deleteJob(editingJobId, employerId);
      setSuccessMsg(`Đã xóa thành công JobID #${res.deleted_job_id} qua sp_DeleteJobPosting!`);
      resetForm();
      onSavedOrDeleted();
    } catch (err) {
      setErrorMsg(err instanceof Error ? err.message : String(err));
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
      <div className="mb-5 flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
        <div>
          <h2 className="text-lg font-bold text-emerald-900">
            Màn hình 3.1 — {editingJobId ? `Cập nhật / Xóa Tin #${editingJobId}` : 'Đăng Tin Tuyển Dụng Mới'} (`JOB_POSTING`)
          </h2>
          <p className="text-sm text-slate-600">
            Gọi trực tiếp Stored Procedures Mục 2.1 (`sp_InsertJobPosting`, `sp_UpdateJobPosting`, `sp_DeleteJobPosting`)
          </p>
        </div>
        {editingJobId && (
          <button
            type="button"
            onClick={resetForm}
            className="rounded-lg border border-slate-300 px-3 py-1.5 text-sm font-medium text-slate-700 hover:bg-slate-50"
          >
            + Chuyển sang Tạo tin mới
          </button>
        )}
      </div>

      {errorMsg && (
        <div className="mb-4 rounded-lg border border-red-200 bg-red-50 p-3 text-sm font-medium text-red-800">
          {errorMsg}
        </div>
      )}
      {successMsg && (
        <div className="mb-4 rounded-lg border border-emerald-200 bg-emerald-50 p-3 text-sm font-medium text-emerald-800">
          {successMsg}
        </div>
      )}

      <form onSubmit={handleSubmit} className="grid grid-cols-1 gap-4 md:grid-cols-2">
        <div>
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Doanh nghiệp (`CompanyID`)
          </label>
          <select
            value={companyId}
            disabled={Boolean(editingJobId)}
            onChange={(e) => setCompanyId(Number(e.target.value))}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm disabled:bg-slate-100"
          >
            {lookups.companies.map((c) => (
              <option key={c.CompanyID} value={c.CompanyID}>
                #{c.CompanyID} — {c.Company_Name} ({c.VerifiedStatus})
              </option>
            ))}
          </select>
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Nhà tuyển dụng thực hiện (`EmployerID`)
          </label>
          <select
            value={employerId}
            onChange={(e) => setEmployerId(Number(e.target.value))}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            {lookups.employers.map((emp) => (
              <option key={emp.EmployerID} value={emp.EmployerID}>
                #{emp.EmployerID} — {emp.FullName} | {emp.Company_Name} ({emp.Business_License_Status})
              </option>
            ))}
          </select>
        </div>

        <div className="md:col-span-2">
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Tiêu đề tin tuyển dụng (`Title` *)
          </label>
          <input
            type="text"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            placeholder="VD: Backend Software Engineer (Python / FastAPI / MySQL)"
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Danh mục nghề nghiệp (`CategoryID` *)
          </label>
          <select
            value={categoryId}
            onChange={(e) => setCategoryId(Number(e.target.value))}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          >
            {lookups.categories.map((cat) => (
              <option key={cat.CategoryID} value={cat.CategoryID}>
                {cat.Level > 1 ? '↳ ' : ''}#{cat.CategoryID} — {cat.CategoryName}
              </option>
            ))}
          </select>
        </div>

        <div className="grid grid-cols-3 gap-2">
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
              Cấp bậc
            </label>
            <select
              value={jobLevel}
              onChange={(e) => setJobLevel(e.target.value as JobLevel)}
              className="w-full rounded-lg border border-slate-300 px-2 py-2 text-sm"
            >
              {JOB_LEVELS.map((lvl) => (
                <option key={lvl} value={lvl}>
                  {lvl}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
              Loại hình
            </label>
            <select
              value={employmentType}
              onChange={(e) => setEmploymentType(e.target.value as EmploymentType)}
              className="w-full rounded-lg border border-slate-300 px-2 py-2 text-sm"
            >
              {EMPLOYMENT_TYPES.map((et) => (
                <option key={et} value={et}>
                  {et}
                </option>
              ))}
            </select>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
              Trạng thái
            </label>
            <select
              value={status}
              onChange={(e) => setStatus(e.target.value as JobStatus)}
              className="w-full rounded-lg border border-slate-300 px-2 py-2 text-sm"
            >
              {JOB_STATUSES.map((st) => (
                <option key={st} value={st}>
                  {st}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Lương tối thiểu (`SalaryMin` - VND)
          </label>
          <input
            type="number"
            value={salaryMin}
            onChange={(e) => setSalaryMin(e.target.value)}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div>
          <label className="mb-1 flex items-center justify-between text-xs font-semibold uppercase text-slate-600">
            <span>Lương tối đa (`SalaryMax` - VND)</span>
            <label className="inline-flex items-center gap-1.5 font-normal normal-case text-slate-700">
              <input
                type="checkbox"
                checked={isNegotiable}
                onChange={(e) => setIsNegotiable(e.target.checked)}
              />
              Lương thỏa thuận (`IsNegotiable`)
            </label>
          </label>
          <input
            type="number"
            value={salaryMax}
            onChange={(e) => setSalaryMax(e.target.value)}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Địa điểm làm việc (`Work_Address` *)
          </label>
          <input
            type="text"
            value={workAddress}
            onChange={(e) => setWorkAddress(e.target.value)}
            placeholder="VD: Lô T2 Đường D1, Khu Công nghệ cao, TP. Thủ Đức, TP.HCM"
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div>
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Giờ làm việc (`WorkingHours`)
          </label>
          <input
            type="text"
            value={workingHours}
            onChange={(e) => setWorkingHours(e.target.value)}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div className="md:col-span-2">
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Mô tả công việc (`Description` *)
          </label>
          <textarea
            rows={3}
            value={description}
            onChange={(e) => setDescription(e.target.value)}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div className="md:col-span-2">
          <label className="mb-1 block text-xs font-semibold uppercase text-slate-600">
            Yêu cầu ứng viên (`Requirement`)
          </label>
          <textarea
            rows={2}
            value={requirement}
            onChange={(e) => setRequirement(e.target.value)}
            className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
          />
        </div>

        <div className="flex flex-wrap items-center gap-3 pt-2 md:col-span-2">
          <button
            type="submit"
            disabled={submitting}
            className="rounded-lg bg-emerald-700 px-5 py-2.5 text-sm font-semibold text-white hover:bg-emerald-800 disabled:opacity-50"
          >
            {editingJobId ? 'Lưu cập nhật (sp_UpdateJobPosting)' : 'Tạo tin mới (sp_InsertJobPosting)'}
          </button>

          {editingJobId && (
            <button
              type="button"
              disabled={submitting}
              onClick={handleDeleteCurrent}
              className="rounded-lg bg-red-600 px-4 py-2.5 text-sm font-semibold text-white hover:bg-red-700 disabled:opacity-50"
            >
              Xóa tin này (sp_DeleteJobPosting)
            </button>
          )}
        </div>
      </form>
    </div>
  );
}
