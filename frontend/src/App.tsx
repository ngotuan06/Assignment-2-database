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
        <div className="mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-4 px-4 py-4">
          <div>
            <h1 className="text-lg font-bold tracking-tight">
              CO2013 Nhóm 2 (CC03) — Nền tảng Tuyển dụng Trực tuyến (`recruitment_db` • 20 Bảng)
            </h1>
            <p className="text-xs text-emerald-100">
              Kết nối trực tiếp MySQL 8.0 Stored Procedures & Cursor Functions theo chuẩn `task.docx`
            </p>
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
              Màn hình 3.2 — Danh sách & Lọc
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
              Màn hình 3.1 — Thêm / Sửa / Xóa Tin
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
              Màn hình 3.3 — Thống kê & Hàm Cursor
            </button>
          </nav>
        </div>
      </header>

      <main className="mx-auto max-w-6xl px-4 py-6">
        {loadError ? (
          <div className="rounded-xl border border-red-200 bg-red-50 p-4 text-sm text-red-800">
            <strong>Không kết nối được FastAPI Backend (`/api/lookups`):</strong> {loadError}. Hãy đảm
            bảo đã chạy `make dev-backend` (cổng 8000) và nạp `recruitment_db`.
          </div>
        ) : !lookups ? (
          <div className="rounded-xl border border-slate-200 bg-white p-8 text-center text-sm text-slate-600">
            Đang tải dữ liệu danh mục từ `recruitment_db`...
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
