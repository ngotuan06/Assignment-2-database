// Màn hình 3.1: Thêm / Sửa / Xóa tin tuyển dụng (Phụ trách: Thân Ngô Tuấn - 2453366)
import { useCallback, useEffect, useMemo, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type {
  EmploymentType,
  JobCreateInput,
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

export function Screen31JobForm({
  lookups,
  editingJobId,
  onClearEditing,
  onSavedOrDeleted,
}: Screen31Props) {
  const defaultEmployerId = lookups.employers[0]?.EmployerID ?? 7;
  const defaultCompanyId = lookups.employers[0]?.CompanyID ?? lookups.companies[0]?.CompanyID ?? 1;
  const defaultCategoryId = lookups.categories[0]?.CategoryID ?? 1;

  const initialFormState: JobCreateInput = useMemo(
    () => ({
      company_id: defaultCompanyId,
      employer_id: defaultEmployerId,
      title: '',
      job_level: 'Mid-level',
      salary_min: 15000000,
      salary_max: 25000000,
      work_address: 'TP. Hồ Chí Minh',
      is_negotiable: 0,
      employment_type: 'Full-time',
      working_hours: '8h/ngày (Thứ 2 - Thứ 6)',
      status: 'Active',
      description: '',
      requirement: '',
      category_id: defaultCategoryId,
    }),
    [defaultCompanyId, defaultEmployerId, defaultCategoryId],
  );

  const [actingEmployerId, setActingEmployerId] = useState<number>(defaultEmployerId);
  const [formData, setFormData] = useState<JobCreateInput>(initialFormState);
  const [loading, setLoading] = useState(false);
  const [feedback, setFeedback] = useState<{ type: 'error' | 'success'; text: string } | null>(null);

  const handleEmployerChange = (empId: number) => {
    setActingEmployerId(empId);
    const emp = lookups.employers.find((e) => e.EmployerID === empId);
    setFormData((prev) => ({
      ...prev,
      employer_id: empId,
      company_id: editingJobId ? prev.company_id : (emp?.CompanyID ?? prev.company_id),
    }));
  };

  const loadEditingJob = useCallback(
    async (jobId: number) => {
      setLoading(true);
      setFeedback(null);
      try {
        const job = await api.getJobDetail(jobId);
        setFormData({
          company_id: job.CompanyID,
          employer_id: job.EmployerID,
          title: job.Title,
          job_level: job.JobLevel,
          salary_min: job.SalaryMin,
          salary_max: job.SalaryMax,
          work_address: job.Work_Address,
          is_negotiable: job.IsNegotiable,
          employment_type: job.EmploymentType,
          working_hours: job.WorkingHours ?? '',
          status: job.Status,
          description: job.Description ?? '',
          requirement: job.Requirement ?? '',
          category_id: job.primary_category_id ?? defaultCategoryId,
        });
        setActingEmployerId(job.EmployerID);
      } catch (err) {
        setFeedback({
          type: 'error',
          text: err instanceof Error ? err.message : String(err),
        });
      } finally {
        setLoading(false);
      }
    },
    [defaultCategoryId],
  );

  useEffect(() => {
    if (editingJobId) {
      void loadEditingJob(editingJobId);
    } else {
      setFormData(initialFormState);
      setActingEmployerId(defaultEmployerId);
    }
  }, [editingJobId, loadEditingJob, initialFormState, defaultEmployerId]);

  const validateClientInput = (): string | null => {
    if (formData.title.trim().length < 3) {
      return 'Tiêu đề vị trí tuyển dụng phải có ít nhất 3 ký tự.';
    }
    if (!formData.work_address.trim()) {
      return 'Vui lòng nhập địa điểm làm việc.';
    }
    if (!formData.description.trim()) {
      return 'Vui lòng nhập mô tả công việc.';
    }
    if (formData.is_negotiable === 0) {
      if (
        formData.salary_min === null ||
        formData.salary_max === null ||
        formData.salary_min <= 0 ||
        formData.salary_min > formData.salary_max
      ) {
        return 'Khi không chọn lương thỏa thuận, cần nhập 0 < Lương tối thiểu <= Lương tối đa.';
      }
    } else if (
      (formData.salary_min !== null && formData.salary_min < 0) ||
      (formData.salary_max !== null && formData.salary_max < 0) ||
      (formData.salary_min !== null &&
        formData.salary_max !== null &&
        formData.salary_min > formData.salary_max)
    ) {
      return 'Khoảng lương tham khảo phải thỏa 0 <= Lương tối thiểu <= Lương tối đa.';
    }
    return null;
  };

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setFeedback(null);

    const validationError = validateClientInput();
    if (validationError) {
      setFeedback({ type: 'error', text: validationError });
      return;
    }

    setLoading(true);
    try {
      if (editingJobId) {
        await api.updateJob(editingJobId, {
          employer_id: formData.employer_id,
          title: formData.title,
          job_level: formData.job_level,
          salary_min: formData.salary_min,
          salary_max: formData.salary_max,
          work_address: formData.work_address,
          is_negotiable: formData.is_negotiable,
          employment_type: formData.employment_type,
          working_hours: formData.working_hours || null,
          status: formData.status,
          description: formData.description,
          requirement: formData.requirement || null,
          category_id: formData.category_id,
        });
        setFeedback({
          type: 'success',
          text: `Đã cập nhật thành công tin tuyển dụng #${editingJobId}.`,
        });
      } else {
        const res = await api.createJob({
          ...formData,
          working_hours: formData.working_hours || null,
          requirement: formData.requirement || null,
        });
        setFeedback({
          type: 'success',
          text: `Đã đăng tin mới thành công (Mã tin #${res.job_id}).`,
        });
        setFormData(initialFormState);
      }
      onSavedOrDeleted();
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    } finally {
      setLoading(false);
    }
  };

  const handleDeleteCurrent = async () => {
    if (!editingJobId) return;
    if (!window.confirm(`Xác nhận xóa tin tuyển dụng #${editingJobId}?`)) return;

    setFeedback(null);
    setLoading(true);
    try {
      await api.deleteJob(editingJobId, actingEmployerId);
      setFeedback({
        type: 'success',
        text: `Đã xóa thành công tin tuyển dụng #${editingJobId}.`,
      });
      onClearEditing();
      setFormData(initialFormState);
      onSavedOrDeleted();
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="space-y-6 rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
      <div className="flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
        <div>
          <h2 className="text-lg font-bold text-slate-900">
            {editingJobId ? `Chỉnh sửa tin tuyển dụng #${editingJobId}` : 'Đăng tin tuyển dụng mới'}
          </h2>
          <p className="text-xs text-slate-500">
            Thêm, cập nhật hoặc xóa tin tuyển dụng và tự động đồng bộ số lượng tin đang mở
          </p>
        </div>
        <div className="flex items-center gap-2 text-xs">
          <label className="font-semibold text-slate-600">Tài khoản HR thực hiện:</label>
          <select
            value={actingEmployerId}
            onChange={(e) => handleEmployerChange(Number(e.target.value))}
            className="rounded-lg border border-slate-300 bg-white px-2.5 py-1.5 text-xs font-medium text-slate-800"
          >
            {lookups.employers.map((emp) => (
              <option key={emp.EmployerID} value={emp.EmployerID}>
                {emp.FullName} ({emp.Company_Name} - {emp.Business_License_Status})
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

      <form onSubmit={handleSubmit} noValidate className="space-y-5">
        <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Công ty tuyển dụng (*)</label>
            <select
              value={formData.company_id}
              disabled={Boolean(editingJobId)}
              onChange={(e) => setFormData({ ...formData, company_id: Number(e.target.value) })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm disabled:bg-slate-100"
            >
              {lookups.companies.map((c) => (
                <option key={c.CompanyID} value={c.CompanyID}>
                  {c.Company_Name} ({c.VerifiedStatus})
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Danh mục ngành nghề (*)</label>
            <select
              value={formData.category_id}
              onChange={(e) => setFormData({ ...formData, category_id: Number(e.target.value) })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            >
              {lookups.categories.map((cat) => (
                <option key={cat.CategoryID} value={cat.CategoryID}>
                  {cat.Level > 1 ? '↳ ' : ''}
                  {cat.CategoryName}
                </option>
              ))}
            </select>
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Trạng thái bài đăng (*)</label>
            <select
              value={formData.status}
              onChange={(e) => setFormData({ ...formData, status: e.target.value as JobStatus })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm font-semibold text-emerald-900"
            >
              <option value="Active">Active (Đang tuyển)</option>
              <option value="Draft">Draft (Bản nháp)</option>
              <option value="Paused">Paused (Tạm dừng)</option>
              <option value="Closed">Closed (Đã đóng)</option>
              <option value="Expired">Expired (Hết hạn)</option>
            </select>
          </div>
        </div>

        <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
          <div className="md:col-span-2">
            <label className="mb-1 block text-xs font-bold text-slate-700">
              Tiêu đề vị trí tuyển dụng <span className="text-red-500">*</span>
            </label>
            <input
              type="text"
              value={formData.title}
              onChange={(e) => setFormData({ ...formData, title: e.target.value })}
              placeholder="Ví dụ: Senior Java Backend Engineer"
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Cấp bậc (*)</label>
            <select
              value={formData.job_level}
              onChange={(e) => setFormData({ ...formData, job_level: e.target.value as JobLevel })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            >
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
        </div>

        <div className="grid grid-cols-1 gap-4 md:grid-cols-4">
          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Lương tối thiểu (VND)</label>
            <input
              type="number"
              value={formData.salary_min ?? ''}
              placeholder={formData.is_negotiable === 1 ? 'Để trống nếu thỏa thuận' : '15000000'}
              onChange={(e) =>
                setFormData({
                  ...formData,
                  salary_min: e.target.value === '' ? null : Number(e.target.value),
                })
              }
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Lương tối đa (VND)</label>
            <input
              type="number"
              value={formData.salary_max ?? ''}
              placeholder={formData.is_negotiable === 1 ? 'Để trống nếu thỏa thuận' : '25000000'}
              onChange={(e) =>
                setFormData({
                  ...formData,
                  salary_max: e.target.value === '' ? null : Number(e.target.value),
                })
              }
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Loại hình</label>
            <select
              value={formData.employment_type}
              onChange={(e) =>
                setFormData({ ...formData, employment_type: e.target.value as EmploymentType })
              }
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            >
              <option value="Full-time">Full-time</option>
              <option value="Part-time">Part-time</option>
              <option value="Contract">Contract</option>
              <option value="Internship">Internship</option>
              <option value="Freelance">Freelance</option>
            </select>
          </div>

          <div className="flex items-center pt-5">
            <label className="flex cursor-pointer items-center gap-2 text-xs font-semibold text-slate-700">
              <input
                type="checkbox"
                checked={formData.is_negotiable === 1}
                onChange={(e) =>
                  setFormData((prev) => ({
                    ...prev,
                    is_negotiable: e.target.checked ? 1 : 0,
                    salary_min: e.target.checked ? null : (prev.salary_min ?? 15000000),
                    salary_max: e.target.checked ? null : (prev.salary_max ?? 25000000),
                  }))
                }
                className="h-4 w-4 rounded border-slate-300 text-emerald-700 focus:ring-emerald-600"
              />
              Lương thỏa thuận
            </label>
          </div>
        </div>

        <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Địa điểm làm việc (*)</label>
            <input
              type="text"
              value={formData.work_address}
              onChange={(e) => setFormData({ ...formData, work_address: e.target.value })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Thời gian làm việc</label>
            <input
              type="text"
              value={formData.working_hours ?? ''}
              onChange={(e) => setFormData({ ...formData, working_hours: e.target.value })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>
        </div>

        <div className="space-y-4">
          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Mô tả công việc (*)</label>
            <textarea
              rows={3}
              value={formData.description}
              onChange={(e) => setFormData({ ...formData, description: e.target.value })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-bold text-slate-700">Yêu cầu ứng viên</label>
            <textarea
              rows={3}
              value={formData.requirement ?? ''}
              onChange={(e) => setFormData({ ...formData, requirement: e.target.value })}
              className="w-full rounded-lg border border-slate-300 px-3 py-2 text-sm"
            />
          </div>
        </div>

        <div className="flex flex-wrap items-center justify-between gap-3 border-t border-slate-100 pt-4">
          <div>
            {editingJobId && (
              <button
                type="button"
                disabled={loading}
                onClick={() => void handleDeleteCurrent()}
                className="rounded-lg border border-red-600 px-4 py-2 text-sm font-semibold text-red-700 hover:bg-red-50 disabled:opacity-50"
              >
                Xóa tin này
              </button>
            )}
          </div>

          <div className="flex gap-2">
            {editingJobId && (
              <button
                type="button"
                onClick={() => {
                  onClearEditing();
                  setFormData(initialFormState);
                }}
                className="rounded-lg border border-slate-300 bg-white px-4 py-2 text-sm font-semibold text-slate-700 hover:bg-slate-50"
              >
                Hủy chỉnh sửa
              </button>
            )}
            <button
              type="submit"
              disabled={loading}
              className="rounded-lg bg-emerald-700 px-5 py-2 text-sm font-semibold text-white hover:bg-emerald-800 disabled:opacity-50"
            >
              {loading ? 'Đang xử lý...' : editingJobId ? 'Lưu thay đổi' : 'Đăng tin mới'}
            </button>
          </div>
        </div>
      </form>
    </div>
  );
}
