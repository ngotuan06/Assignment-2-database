import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { api } from '../../lib/api';
import type {
  ApplicationRow,
  ApplicationStatus,
  JobPostingRow,
  LookupsResponse,
} from '../../types/recruitment';

interface ApplicationsPanelProps {
  lookups: LookupsResponse;
  refreshTrigger: number;
  onDataChanged: () => void;
}

const APP_STATUS_OPTIONS: ApplicationStatus[] = [
  'Submitted',
  'Reviewing',
  'Interviewing',
  'Offered',
  'Accepted',
  'Rejected',
  'Withdrawn',
];

const APP_STATUS_BADGE: Record<ApplicationStatus, string> = {
  Submitted: 'bg-sky-50 text-sky-700 ring-1 ring-sky-600/20',
  Reviewing: 'bg-indigo-50 text-indigo-700 ring-1 ring-indigo-600/20',
  Interviewing: 'bg-amber-50 text-amber-700 ring-1 ring-amber-600/20',
  Offered: 'bg-emerald-50 text-emerald-700 ring-1 ring-emerald-600/20',
  Accepted: 'bg-emerald-100 text-emerald-800 ring-1 ring-emerald-700/30',
  Rejected: 'bg-rose-50 text-rose-700 ring-1 ring-rose-600/20',
  Withdrawn: 'bg-slate-100 text-slate-600 ring-1 ring-slate-500/20',
};

export function ApplicationsPanel({
  lookups,
  refreshTrigger,
  onDataChanged,
}: ApplicationsPanelProps) {
  const [applications, setApplications] = useState<ApplicationRow[]>([]);
  const [jobs, setJobs] = useState<JobPostingRow[]>([]);
  const [statusFilter, setStatusFilter] = useState<string>('ALL');
  const [loading, setLoading] = useState(false);

  const [jobId, setJobId] = useState<number>(6);
  const [resumeId, setResumeId] = useState<number>(lookups.resumes[0]?.ResumeID ?? 1);
  const [coverLetter, setCoverLetter] = useState('');

  const [editingAppId, setEditingAppId] = useState<number | null>(null);
  const [editJobId, setEditJobId] = useState<number>(1);
  const [editResumeId, setEditResumeId] = useState<number>(1);
  const [editStatus, setEditStatus] = useState<ApplicationStatus>('Submitted');
  const [editCoverLetter, setEditCoverLetter] = useState('');

  const [feedback, setFeedback] = useState<{ type: 'error' | 'success'; text: string } | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      const [appsRes, jobsRes] = await Promise.all([
        api.getApplications(),
        api.searchJobs({ status: 'ALL', sort_by: 'newest' }),
      ]);
      setApplications(appsRes.items);
      setJobs(jobsRes.items);
      if (jobsRes.items.length > 0 && !jobsRes.items.some((j) => j.JobID === jobId)) {
        setJobId(jobsRes.items[0].JobID);
      }
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    } finally {
      setLoading(false);
    }
  }, [jobId]);

  useEffect(() => {
    void loadData();
  }, [loadData, refreshTrigger]);

  const handleSubmitNew = async (e: FormEvent) => {
    e.preventDefault();
    setFeedback(null);
    try {
      const res = await api.createApplication({
        job_id: jobId,
        resume_id: resumeId,
        status: 'Submitted',
        cover_letter: coverLetter.trim() || null,
      });
      setFeedback({
        type: 'success',
        text: `${res.message} (Mã đơn #${res.application_id})`,
      });
      setCoverLetter('');
      onDataChanged();
      await loadData();
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    }
  };

  const handleStartEdit = (app: ApplicationRow) => {
    setFeedback(null);
    setEditingAppId(app.ApplicationID);
    setEditJobId(app.JobID);
    setEditResumeId(app.ResumeID);
    setEditStatus(app.Status);
    setEditCoverLetter(app.Cover_Letter ?? '');
  };

  const handleSaveEdit = async (appId: number) => {
    setFeedback(null);
    try {
      const res = await api.updateApplication(appId, {
        job_id: editJobId,
        resume_id: editResumeId,
        status: editStatus,
        cover_letter: editCoverLetter.trim() || null,
      });
      setFeedback({ type: 'success', text: `${res.message} (#${appId})` });
      setEditingAppId(null);
      onDataChanged();
      await loadData();
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    }
  };

  const handleDeleteApp = async (app: ApplicationRow) => {
    if (!window.confirm(`Xác nhận xóa đơn ứng tuyển #${app.ApplicationID}?`)) return;
    setFeedback(null);
    try {
      await api.deleteApplication(app.ApplicationID);
      setFeedback({
        type: 'success',
        text: `Đã xóa đơn ứng tuyển #${app.ApplicationID}.`,
      });
      if (editingAppId === app.ApplicationID) {
        setEditingAppId(null);
      }
      onDataChanged();
      await loadData();
    } catch (err) {
      setFeedback({
        type: 'error',
        text: err instanceof Error ? err.message : String(err),
      });
    }
  };

  const visibleApps =
    statusFilter === 'ALL'
      ? applications
      : applications.filter((a) => a.Status === statusFilter);

  return (
    <div className="space-y-6">
      {feedback && (
        <div
          className={`rounded-xl border p-3.5 text-sm font-medium ${
            feedback.type === 'error'
              ? 'border-red-200 bg-red-50 text-red-800'
              : 'border-emerald-200 bg-emerald-50 text-emerald-800'
          }`}
        >
          {feedback.text}
        </div>
      )}

      <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="mb-4 border-b border-slate-100 pb-3">
          <h2 className="text-lg font-bold text-slate-900">Nộp hồ sơ ứng tuyển mới</h2>
          <p className="text-xs text-slate-500">
            Hệ thống tự động kiểm tra trạng thái tin tuyển dụng và chống nộp trùng đơn của cùng ứng viên
          </p>
        </div>

        <form onSubmit={handleSubmitNew} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Tin tuyển dụng</label>
              <select
                value={jobId}
                onChange={(e) => setJobId(Number(e.target.value))}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                {jobs.map((j) => (
                  <option key={j.JobID} value={j.JobID}>
                    #{j.JobID} [{j.Status}] &mdash; {j.Title} ({j.Company_Name})
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold text-slate-600">Hồ sơ CV ứng viên</label>
              <select
                value={resumeId}
                onChange={(e) => setResumeId(Number(e.target.value))}
                className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
              >
                {lookups.resumes.map((r) => (
                  <option key={r.ResumeID} value={r.ResumeID}>
                    CV #{r.ResumeID} &mdash; {r.CandidateName}: {r.Title}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold text-slate-600">Thư giới thiệu (Cover Letter)</label>
            <textarea
              rows={2}
              value={coverLetter}
              onChange={(e) => setCoverLetter(e.target.value)}
              placeholder="Giới thiệu ngắn gọn kinh nghiệm phù hợp với vị trí..."
              className="w-full rounded-lg border border-slate-300 bg-white px-3 py-2 text-sm focus:border-emerald-600 focus:outline-none"
            />
          </div>

          <div className="flex justify-end">
            <button
              type="submit"
              className="rounded-lg bg-emerald-700 px-5 py-2 text-sm font-semibold text-white shadow-sm hover:bg-emerald-800"
            >
              Nộp hồ sơ ứng tuyển
            </button>
          </div>
        </form>
      </div>

      <div className="rounded-xl border border-slate-200 bg-white p-6 shadow-sm">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-3 border-b border-slate-100 pb-4">
          <div>
            <h3 className="text-lg font-bold text-slate-900">Danh sách đơn ứng tuyển</h3>
            <p className="text-xs text-slate-500">Hiển thị {visibleApps.length} đơn ứng tuyển</p>
          </div>
          <div className="flex items-center gap-2 text-xs">
            <label className="font-semibold text-slate-600">Lọc trạng thái:</label>
            <select
              value={statusFilter}
              onChange={(e) => setStatusFilter(e.target.value)}
              className="rounded-lg border border-slate-300 bg-white px-3 py-1.5 text-xs font-medium"
            >
              <option value="ALL">Tất cả trạng thái</option>
              {APP_STATUS_OPTIONS.map((st) => (
                <option key={st} value={st}>
                  {st}
                </option>
              ))}
            </select>
          </div>
        </div>

        <div className="overflow-x-auto rounded-lg border border-slate-200">
          <table className="w-full border-collapse text-left text-sm">
            <thead>
              <tr className="border-b border-slate-200 bg-slate-50 text-xs font-semibold uppercase tracking-wide text-slate-600">
                <th className="px-3.5 py-3">Mã</th>
                <th className="px-3.5 py-3">Ứng viên &amp; Hồ sơ CV</th>
                <th className="px-3.5 py-3">Vị trí ứng tuyển</th>
                <th className="px-3.5 py-3">Trạng thái</th>
                <th className="px-3.5 py-3 text-right">Thao tác</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {loading ? (
                <tr>
                  <td colSpan={5} className="px-4 py-8 text-center text-slate-500">
                    Đang tải danh sách đơn...
                  </td>
                </tr>
              ) : visibleApps.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-4 py-8 text-center text-slate-500">
                    Không có đơn ứng tuyển phù hợp.
                  </td>
                </tr>
              ) : (
                visibleApps.map((app) => {
                  const isEditing = editingAppId === app.ApplicationID;
                  return (
                    <tr key={app.ApplicationID} className="align-top hover:bg-slate-50/70">
                      <td className="px-3.5 py-3.5 font-mono text-xs font-semibold text-slate-500">
                        #{app.ApplicationID}
                      </td>
                      <td className="px-3.5 py-3.5">
                        {isEditing ? (
                          <select
                            value={editResumeId}
                            onChange={(e) => setEditResumeId(Number(e.target.value))}
                            className="w-full rounded-lg border border-slate-300 bg-white px-2.5 py-1.5 text-xs"
                          >
                            {lookups.resumes.map((r) => (
                              <option key={r.ResumeID} value={r.ResumeID}>
                                CV #{r.ResumeID} &mdash; {r.CandidateName}: {r.Title}
                              </option>
                            ))}
                          </select>
                        ) : (
                          <>
                            <div className="font-semibold text-slate-900">{app.CandidateName}</div>
                            <div className="text-xs text-slate-600">
                              CV #{app.ResumeID} &mdash; {app.ResumeTitle}
                            </div>
                          </>
                        )}
                      </td>
                      <td className="px-3.5 py-3.5">
                        {isEditing ? (
                          <select
                            value={editJobId}
                            onChange={(e) => setEditJobId(Number(e.target.value))}
                            className="w-full rounded-lg border border-slate-300 bg-white px-2.5 py-1.5 text-xs"
                          >
                            {jobs.map((j) => (
                              <option key={j.JobID} value={j.JobID}>
                                #{j.JobID} [{j.Status}] &mdash; {j.Title}
                              </option>
                            ))}
                          </select>
                        ) : (
                          <>
                            <div className="font-medium text-slate-900">
                              #{app.JobID} &mdash; {app.JobTitle}
                            </div>
                            <div className="text-xs text-slate-500">
                              {app.Company_Name} ({app.JobStatus})
                            </div>
                          </>
                        )}
                      </td>
                      <td className="px-3.5 py-3.5">
                        {isEditing ? (
                          <select
                            value={editStatus}
                            onChange={(e) => setEditStatus(e.target.value as ApplicationStatus)}
                            className="rounded-lg border border-slate-300 bg-white px-2.5 py-1.5 text-xs font-medium"
                          >
                            {APP_STATUS_OPTIONS.map((st) => (
                              <option key={st} value={st}>
                                {st}
                              </option>
                            ))}
                          </select>
                        ) : (
                          <span
                            className={`inline-flex rounded-full px-2.5 py-0.5 text-xs font-semibold ${
                              APP_STATUS_BADGE[app.Status] ?? 'bg-slate-100 text-slate-700'
                            }`}
                          >
                            {app.Status}
                          </span>
                        )}
                      </td>
                      <td className="px-3.5 py-3.5 text-right">
                        <div className="inline-flex gap-2">
                          {isEditing ? (
                            <>
                              <button
                                type="button"
                                onClick={() => void handleSaveEdit(app.ApplicationID)}
                                className="rounded-lg bg-emerald-700 px-3 py-1 text-xs font-semibold text-white hover:bg-emerald-800"
                              >
                                Lưu
                              </button>
                              <button
                                type="button"
                                onClick={() => setEditingAppId(null)}
                                className="rounded-lg border border-slate-300 bg-white px-3 py-1 text-xs font-semibold text-slate-700 hover:bg-slate-100"
                              >
                                Hủy
                              </button>
                            </>
                          ) : (
                            <>
                              <button
                                type="button"
                                onClick={() => handleStartEdit(app)}
                                className="rounded-lg border border-emerald-600 px-3 py-1 text-xs font-semibold text-emerald-700 hover:bg-emerald-50"
                              >
                                Sửa
                              </button>
                              <button
                                type="button"
                                onClick={() => void handleDeleteApp(app)}
                                className="rounded-lg border border-rose-600 px-3 py-1 text-xs font-semibold text-rose-700 hover:bg-rose-50"
                              >
                                Xóa
                              </button>
                            </>
                          )}
                        </div>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
