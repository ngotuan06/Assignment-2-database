import { useCallback, useEffect, useState } from 'react';
import { Screen31JobForm } from './components/Screen31_JobForm/Screen31JobForm';
import { Screen32JobList } from './components/Screen32_JobList/Screen32JobList';
import { Screen33AnalyticsAndFunctions } from './components/Screen33_AnalyticsAndFunctions/Screen33AnalyticsAndFunctions';
import { api } from './lib/api';
import type { LookupsResponse } from './types/recruitment';

type TabKey = '3.2' | '3.1' | '3.3';

export default function App() {
  const [activeTab, setActiveTab] = useState<TabKey>('3.2');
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
    setActiveTab('3.1');
  };

  return (
    <div className="min-h-screen bg-slate-50">
      <header className="border-b border-emerald-900/10 bg-emerald-900 text-white shadow">
        <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-4 py-3.5">
          <div>
            <h1 className="text-base font-bold">Hệ thống Tuyển dụng — Nhóm 2 (CC03)</h1>
            <p className="text-xs text-emerald-100">Assignment 2 — Hệ Cơ sở Dữ liệu (CO2013)</p>
          </div>
          <nav className="flex flex-wrap gap-2">
            <button
              type="button"
              onClick={() => setActiveTab('3.2')}
              className={`rounded-lg px-3.5 py-2 text-xs font-semibold transition ${
                activeTab === '3.2'
                  ? 'bg-white text-emerald-900 shadow-sm'
                  : 'bg-emerald-800/70 text-emerald-50 hover:bg-emerald-800'
              }`}
            >
              Danh sách việc làm (3.2)
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('3.1')}
              className={`rounded-lg px-3.5 py-2 text-xs font-semibold transition ${
                activeTab === '3.1'
                  ? 'bg-white text-emerald-900 shadow-sm'
                  : 'bg-emerald-800/70 text-emerald-50 hover:bg-emerald-800'
              }`}
            >
              Đăng / Sửa tin (3.1)
            </button>
            <button
              type="button"
              onClick={() => setActiveTab('3.3')}
              className={`rounded-lg px-3.5 py-2 text-xs font-semibold transition ${
                activeTab === '3.3'
                  ? 'bg-white text-emerald-900 shadow-sm'
                  : 'bg-emerald-800/70 text-emerald-50 hover:bg-emerald-800'
              }`}
            >
              Thống kê & Đánh giá CV (3.3)
            </button>
          </nav>
        </div>
      </header>

      <main className="mx-auto max-w-6xl px-4 py-6">
        {loadError ? (
          <div className="rounded-xl border border-red-200 bg-red-50 p-4 text-sm text-red-800">
            <strong>Lỗi kết nối API:</strong> {loadError}
          </div>
        ) : !lookups ? (
          <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-600">
            Đang tải dữ liệu...
          </div>
        ) : (
          <>
            {activeTab === '3.1' && (
              <Screen31JobForm
                lookups={lookups}
                editingJobId={editingJobId}
                onClearEditing={() => setEditingJobId(null)}
                onSavedOrDeleted={handleDataChanged}
              />
            )}
            {activeTab === '3.2' && (
              <Screen32JobList
                lookups={lookups}
                refreshTrigger={refreshTrigger}
                onCreateNewJob={() => {
                  setEditingJobId(null);
                  setActiveTab('3.1');
                }}
                onSelectEditJob={handleEditFromList}
                onDeletedFromList={handleDataChanged}
              />
            )}
            {activeTab === '3.3' && (
              <Screen33AnalyticsAndFunctions
                lookups={lookups}
                refreshTrigger={refreshTrigger}
              />
            )}
          </>
        )}
      </main>
    </div>
  );
}
