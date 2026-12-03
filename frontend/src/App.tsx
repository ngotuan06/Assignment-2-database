import { useCallback, useEffect, useState } from 'react';
import { ApplicationsPanel } from './components/ApplicationsPanel/ApplicationsPanel';
import { Screen31JobForm } from './components/Screen31_JobForm/Screen31JobForm';
import { Screen32JobList } from './components/Screen32_JobList/Screen32JobList';
import { Screen33AnalyticsAndFunctions } from './components/Screen33_AnalyticsAndFunctions/Screen33AnalyticsAndFunctions';
import { api } from './lib/api';
import type { LookupsResponse } from './types/recruitment';

type TabKey = 'jobs' | 'post-job' | 'applications' | 'analytics';

const NAV_ITEMS: { key: TabKey; label: string }[] = [
  { key: 'jobs', label: 'Việc làm' },
  { key: 'post-job', label: 'Đăng tin tuyển dụng' },
  { key: 'applications', label: 'Đơn ứng tuyển' },
  { key: 'analytics', label: 'Thống kê & Đánh giá' },
];

export default function App() {
  const [activeTab, setActiveTab] = useState<TabKey>('jobs');
  const [lookups, setLookups] = useState<LookupsResponse | null>(null);
  const [editingJobId, setEditingJobId] = useState<number | null>(null);
  const [refreshTrigger, setRefreshTrigger] = useState(0);
  const [loadError, setLoadError] = useState<string | null>(null);

  const reloadLookups = useCallback(() => {
    api
      .getLookups()
      .then((data) => {
        setLookups(data);
        setLoadError(null);
      })
      .catch((err: Error) => setLoadError(err.message));
  }, []);

  useEffect(() => {
    reloadLookups();
  }, [reloadLookups]);

  const handleDataChanged = () => {
    setRefreshTrigger((n) => n + 1);
    reloadLookups();
  };

  const handleEditFromList = (jobId: number) => {
    setEditingJobId(jobId);
    setActiveTab('post-job');
  };

  return (
    <div className="flex min-h-screen flex-col bg-slate-50 text-slate-900">
      <header className="sticky top-0 z-20 border-b border-slate-200 bg-white/95 backdrop-blur">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-4 py-3">
          <div className="flex items-center gap-3">
            <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-emerald-700 text-white shadow-sm">
              <svg className="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                <path strokeLinecap="round" strokeLinejoin="round" d="M3 10h18v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-9z" />
                <path strokeLinecap="round" strokeLinejoin="round" d="M8 10V6a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v4" />
              </svg>
            </div>
            <div>
              <h1 className="text-base font-bold tracking-tight text-slate-900">RecruitHub</h1>
              <p className="text-xs text-slate-500">Nền tảng Tuyển dụng &amp; Quản trị Nhân sự</p>
            </div>
          </div>

          <nav className="flex flex-wrap items-center gap-1.5 rounded-xl bg-slate-100 p-1">
            {NAV_ITEMS.map((item) => {
              const isActive = activeTab === item.key;
              return (
                <button
                  key={item.key}
                  type="button"
                  onClick={() => {
                    if (item.key === 'post-job' && activeTab !== 'post-job') {
                      setEditingJobId(null);
                    }
                    setActiveTab(item.key);
                  }}
                  className={`rounded-lg px-3.5 py-2 text-xs font-semibold transition ${
                    isActive
                      ? 'bg-emerald-700 text-white shadow-sm'
                      : 'text-slate-600 hover:bg-white hover:text-slate-900'
                  }`}
                >
                  {item.label}
                </button>
              );
            })}
          </nav>
        </div>
      </header>

      <main className="mx-auto w-full max-w-6xl flex-1 px-4 py-6">
        {loadError ? (
          <div className="rounded-xl border border-red-200 bg-red-50 p-4 text-sm text-red-800">
            <strong>Lỗi kết nối hệ thống:</strong> {loadError}
          </div>
        ) : !lookups ? (
          <div className="rounded-xl border border-slate-200 bg-white p-10 text-center text-sm text-slate-500 shadow-sm">
            Đang tải dữ liệu tuyển dụng...
          </div>
        ) : (
          <>
            {activeTab === 'jobs' && (
              <Screen32JobList
                lookups={lookups}
                refreshTrigger={refreshTrigger}
                onCreateNewJob={() => {
                  setEditingJobId(null);
                  setActiveTab('post-job');
                }}
                onSelectEditJob={handleEditFromList}
                onDeletedFromList={handleDataChanged}
              />
            )}
            {activeTab === 'post-job' && (
              <Screen31JobForm
                lookups={lookups}
                editingJobId={editingJobId}
                onClearEditing={() => setEditingJobId(null)}
                onSavedOrDeleted={handleDataChanged}
              />
            )}
            {activeTab === 'applications' && (
              <ApplicationsPanel
                lookups={lookups}
                refreshTrigger={refreshTrigger}
                onDataChanged={handleDataChanged}
              />
            )}
            {activeTab === 'analytics' && (
              <Screen33AnalyticsAndFunctions
                lookups={lookups}
                refreshTrigger={refreshTrigger}
              />
            )}
          </>
        )}
      </main>

      <footer className="border-t border-slate-200 bg-white py-3 text-center text-xs text-slate-500">
        RecruitHub &middot; Hệ thống Tuyển dụng Trực tuyến
      </footer>
    </div>
  );
}
