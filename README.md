# Assignment 2 — Online Recruitment Platform (`recruitment_db`)

**Môn học:** Hệ Cơ sở Dữ liệu (`CO2013` — Trường ĐH Bách Khoa ĐHQG-HCM)  
**Lớp / Nhóm:** `CC03` — **Nhóm 2** | **GVHD:** Thầy Dương Huỳnh Anh Đức  
**Sơ đồ EERD chuẩn:** [`docs/Final.drawio`](docs/Final.drawio) / [`docs/Final-EERD (Phan 4).drawio.png`](docs/Final-EERD%20(Phan%204).drawio.png) (**Đúng 20 bảng — chuẩn 3NF**)

---

## Bắt đầu nhanh với GitHub Codespaces (Khuyên dùng cho cả nhóm)

Không cần cài đặt MySQL, Python hay Node.js trên máy cá nhân:

1. Bấm nút xanh **`<> Code`** ở góc phải trên GitHub -> chọn tab **`Codespaces`** -> bấm **`Create codespace on main`**.
2. Đợi Codespace khởi tạo tự động (MySQL 8.0 + 20 bảng + dữ liệu mẫu + thư viện Backend/Frontend + Git Hooks).
3. Tạo nhánh làm việc riêng của bạn trước khi sửa code (xem chi tiết tại **[CONTRIBUTING.md](CONTRIBUTING.md)**):
   ```bash
   git checkout -b feat/mX-ten-phan-viec
   ```
4. Các lệnh thông dụng trong Terminal của Codespace:
   ```bash
   # Nạp CSDL 20 bảng & chạy kiểm thử SQL theo từng thành viên:
   bash scripts/run_member_sql.sh m1_phuc   # hoặc m2_nam | m3_nhat | m4_minh | m5_tuan | all

   # Chạy FastAPI Backend tại cổng 8000 (Swagger UI: /docs):
   make dev-backend

   # Chạy React + Vite Frontend tại cổng 5173 (3 màn hình 3.1, 3.2, 3.3):
   make dev-frontend

   # Chạy kiểm thử tự động Backend:
   make test-backend
   ```
   *(Nếu clone về máy Windows cá nhân đã cài sẵn MySQL 8.0, dùng lệnh `powershell -ExecutionPolicy Bypass -File .\scripts\run_member_sql.ps1 -Member <mã>`).*

---

## Cấu trúc Thư mục Dự án

```text
Assignment-2-database/
├── .devcontainer/                 # Cấu hình GitHub Codespaces (Python 3.11 + Node 20 + MySQL 8.0)
├── .github/
│   ├── workflows/ci.yml           # GitHub Actions CI tự động test MySQL 8.0 + Backend + Frontend trên mỗi PR
│   ├── PULL_REQUEST_TEMPLATE.md   # Mẫu checklist bắt buộc khi tạo Pull Request
│   └── CODEOWNERS                 # Bảo vệ các tệp nền tảng dùng chung
├── .githooks/                     # Hook tự động chặn commit thẳng vào main & kiểm tra Conventional Commit
├── database/
│   ├── sql_base/                  # CSDL nền 20 bảng chuẩn Final.drawio + Seed >= 5 dòng/bảng (KHÔNG TỰ Ý SỬA)
│   │   ├── 01_schema_chot.sql
│   │   ├── 02_seed_chot.sql
│   │   └── 03_verify_schema_and_seed.sql
│   └── sql_members/               # 5 module SQL độc lập của 5 thành viên (AI LÀM PHẦN NÀO SỬA ĐÚNG FILE ĐÓ)
│       ├── m1_phuc_2452999_queries_2_3.sql
│       ├── m2_nam_2452788_triggers_2_2_1.sql
│       ├── m3_nhat_2412466_crud_2_1_and_fn_2_4_1.sql
│       ├── m3_nhat_2412466_test.sql
│       ├── m4_minh_2452764_fn_2_4_2.sql
│       └── m5_tuan_2453366_derived_2_2_2.sql
├── backend/                       # FastAPI Backend kết nối trực tiếp recruitment_db (Phụ trách: Nhật)
├── frontend/                      # React + TypeScript + Tailwind cho đúng 3 màn hình 3.1, 3.2, 3.3 (Minh & Tuấn)
├── scripts/                       # Script nạp & kiểm thử SQL đa nền tảng (.sh cho Codespaces/Linux, .ps1 cho Windows)
├── docs/                          # Sơ đồ Final.drawio, đề bài task.docx, bảng phân công & tài liệu 20 bảng
└── CONTRIBUTING.md                # QUY TẮC BẮT BUỘC VỀ NHÁNH, COMMIT, PULL REQUEST & MERGE
```

---

## Bảng Phân công Nhóm 2 (CC03)

| Thành viên | MSSV | Phần 1 & 2 (SQL trên `recruitment_db` - 20 bảng) | Phần 3 (3 Màn hình Web App / Báo cáo) | Mã test |
| :--- | :---: | :--- | :--- | :---: |
| **Nguyễn Đình Phúc** *(Leader)* | `2452999` | Mục `1.1` (DDL 20 bảng) & Mục `2.3` (`sp_SearchJobPostings`, `sp_GetCompanyRecruitmentAnalytics`) | Phối hợp Màn hình `3.3` + Tổng hợp Báo cáo | `m1_phuc` |
| **Nguyễn Hoài Nam** | `2452788` | Mục `1.2` (Seed 20 bảng) & Mục `2.2.1` (1 ràng buộc nghiệp vụ cần Trigger trên `APPLICATION`) | Kịch bản demo Trigger `2.2.1` & Báo cáo | `m2_nam` |
| **Huỳnh Minh Nhật** | `2412466` | Mục `2.1` (3 SP Thêm/Sửa/Xóa `JOB_POSTING`) & Mục `2.4.1` (`fn_CalculateCandidateJobMatchScore`) | Toàn bộ FastAPI Backend, dịch lỗi SQL->HTTP & Tích hợp | `m3_nhat` |
| **Phạm Nguyễn Nhật Minh** | `2452764` | Mục `2.4.2` (`fn_CalculateResumeExperienceMonths` gộp khoảng thời gian trùng) | Màn hình `3.2` (Danh sách + Lọc/Sắp xếp + Sửa/Xóa) & `3.3` | `m4_minh` |
| **Thân Ngô Tuấn** | `2453366` | Mục `2.2.2` (1 chuỗi Trigger dẫn xuất `B -> A`: `Open_Positions -> JobCount`) | Màn hình `3.1` (Form Thêm/Sửa/Xóa `JOB_POSTING`) | `m5_tuan` |

> **Đọc kỹ [CONTRIBUTING.md](CONTRIBUTING.md) trước khi commit & tạo Pull Request!**
