# QUY TẮC LÀM VIỆC NHÓM, COMMIT & MERGE TRÊN GITHUB CODESPACES — NHÓM 2 (CC03)

Tài liệu này quy định thống nhất cách sử dụng **GitHub Codespaces**, đặt tên nhánh, viết **Commit**, mở **Pull Request (PR)** và **Merge** trên kho mã nguồn `ngotuan06/Assignment-2-database` để cả 5 thành viên làm việc độc lập, **0 đụng độ file (0 merge conflict)** và **0 làm hỏng nhánh `main`**.

---

## 1. Cách mở & sử dụng GitHub Codespaces (Không cần cài MySQL/Python/Node trên máy)

1. Truy cập repo: `https://github.com/ngotuan06/Assignment-2-database`
2. Bấm nút xanh **`<> Code`** -> chuyển sang tab **`Codespaces`** -> bấm **`Create codespace on main`**.
3. Đợi khoảng 1–2 phút lần đầu tiên: Codespace sẽ **tự động**:
   - Dựng container **MySQL 8.0** (`recruitment_db` — đúng **20 bảng** theo `docs/Final.drawio` + dữ liệu mẫu `>= 5` dòng/bảng).
   - Cài sẵn Python 3.11 + FastAPI + Pytest, Node.js 20 + React/Vite, tiện ích duyệt bảng MySQL trực quan (**Database Client**) và tiện ích xem sơ đồ **Draw.io** ngay trong VS Code Web/Desktop.
   - Kích hoạt tự động bộ chặn lỗi Git Hooks (`.githooks/pre-commit` & `.githooks/commit-msg`).
4. **Các lệnh chạy nhanh ngay trong Terminal của Codespace:**
   ```bash
   # 1. Nạp lại CSDL 20 bảng & tự test riêng phần SQL của bạn:
   bash scripts/run_member_sql.sh m1_phuc   # hoặc: m2_nam | m3_nhat | m4_minh | m5_tuan | all

   # 2. Chạy Backend FastAPI (cổng 8000 -> mở /docs để thử API trực tiếp):
   make dev-backend

   # 3. Mở thêm 1 tab Terminal để chạy Frontend React (cổng 5173):
   make dev-frontend
   ```
   > **Mẹo xem bảng MySQL trực quan trong Codespace:** Bấm biểu tượng hình trụ **Database** ở thanh công cụ bên trái -> tạo kết nối MySQL với `Host: db`, `Port: 3306`, `Username: root`, `Password: root1234`, `Database: recruitment_db`.

---

## 2. Ranh giới Sở hữu File (Chống xung đột code giữa 5 thành viên)

> **NGUYÊN TẮC SỐ 1:** Ai phụ trách phần nào **CHỈ sửa đúng file/thư mục của người đó**. Tuyệt đối **KHÔNG tự ý sửa `database/sql_base/*`** khi chưa thảo luận và chốt với cả nhóm.

| Thành viên | MSSV | File / Thư mục được phép chỉnh sửa | Lệnh tự kiểm tra trước khi Commit |
| :--- | :---: | :--- | :--- |
| **Nguyễn Đình Phúc** *(Nhóm trưởng)* | `2452999` | `database/sql_members/m1_phuc_2452999_queries_2_3.sql`<br>`docs/` (tổng hợp Báo cáo & Slide) | `bash scripts/run_member_sql.sh m1_phuc` |
| **Nguyễn Hoài Nam** | `2452788` | `database/sql_members/m2_nam_2452788_triggers_2_2_1.sql` | `bash scripts/run_member_sql.sh m2_nam` |
| **Huỳnh Minh Nhật** | `2412466` | `database/sql_members/m3_nhat_2412466_*.sql`<br>`backend/` | `bash scripts/run_member_sql.sh m3_nhat`<br>`pytest -q backend/tests` |
| **Phạm Nguyễn Nhật Minh** | `2452764` | `database/sql_members/m4_minh_2452764_fn_2_4_2.sql`<br>`frontend/src/components/Screen32_JobList/`<br>`frontend/src/components/Screen33_AnalyticsAndFunctions/` | `bash scripts/run_member_sql.sh m4_minh`<br>`cd frontend && npm run build` |
| **Thân Ngô Tuấn** *(Chủ repo)* | `2453366` | `database/sql_members/m5_tuan_2453366_derived_2_2_2.sql`<br>`frontend/src/components/Screen31_JobForm/` | `bash scripts/run_member_sql.sh m5_tuan`<br>`cd frontend && npm run build` |

---

## 3. Quy tắc Quản lý Nhánh (Branching Rules)

1. **Nhánh `main` là nhánh bảo vệ (Protected Branch):**
   - Luôn ở trạng thái chạy tốt 100%.
   - **CẤM commit trực tiếp trên `main`** (Git Hook `.githooks/pre-commit` sẽ tự động chặn nếu bạn quên chuyển nhánh).
   - **CẤM tuyệt đối `git push --force` lên `main`.**
2. **Quy tắc đặt tên nhánh làm việc cá nhân:**
   Trước khi bắt đầu code trong Codespace, luôn tạo nhánh mới từ `main` mới nhất:
   ```bash
   git checkout main
   git pull origin main
   git checkout -b <loại>/<mã-thành-viên>-<tên-ngắn-gọn>
   ```
   **Tên nhánh chuẩn cho 5 thành viên:**
   - Phúc: `feat/m1-phuc-queries-2.3`
   - Nam: `feat/m2-nam-trigger-2.2.1`
   - Nhật: `feat/m3-nhat-backend-2.1`
   - Minh: `feat/m4-minh-fn-ui-3.2-3.3`
   - Tuấn: `feat/m5-tuan-trigger-ui-3.1`
   - Sửa lỗi nhỏ sau khi đã merge: `fix/m2-nam-update-trigger-msg`, `docs/m1-phuc-final-report`...

---

## 4. Quy tắc Commit (Conventional Commits)

Mỗi commit phải gọn, rõ nghĩa (1 thay đổi logic/commit) và tuân thủ định dạng **Conventional Commits** (được `.githooks/commit-msg` kiểm tra tự động):

```text
<type>(<scope>): <Mô tả ngắn gọn 5-72 ký tự, viết hoa chữ đầu, không dấu chấm cuối>
```

- **`<type>` hợp lệ:**
  - `feat`: Thêm mới Trigger, Procedure, Function hoặc giao diện
  - `fix`: Sửa lỗi SQL, API hoặc UI
  - `test`: Bổ sung hoặc chỉnh sửa kịch bản kiểm thử
  - `docs`: Cập nhật báo cáo, tài liệu hướng dẫn
  - `refactor`: Làm sạch code không đổi hành vi
  - `ci` / `chore`: Cấu hình GitHub Actions, Codespaces, thư viện
- **`<scope>` hợp lệ:** `sql-base` | `m1-phuc` | `m2-nam` | `m3-nhat` | `m4-minh` | `m5-tuan` | `backend` | `frontend` | `codespace` | `report`

**Ví dụ ĐÚNG:**
```bash
git commit -m "feat(m2-nam): Add BEFORE INSERT/UPDATE triggers on APPLICATION"
git commit -m "feat(m4-minh): Implement interval merging cursor in fn 2.4.2"
git commit -m "feat(m5-tuan): Build Screen 3.1 job CRUD form with validation"
```

**Ví dụ SAI (sẽ bị Git Hook từ chối ngay):**
```bash
git commit -m "update code"          # Thiếu type và scope
git commit -m "done phan cua nam."   # Sai format và có dấu chấm cuối dòng
```

> **Cấm commit rác & thông tin nhạy cảm:** Tuyệt đối không commit `.env`, `node_modules/`, `__pycache__/`, `dist/`, hoặc file `.zip`.

---

## 5. Quy trình Đẩy code, Tạo Pull Request (PR) & Merge chuẩn

Khi hoàn thành phần việc trên nhánh riêng:

### Bước 1 — Tự chạy kiểm thử tại chỗ trong Codespace
```bash
bash scripts/run_member_sql.sh <mã_của_bạn>
# Nếu có sửa Frontend:
cd frontend && npm run build && cd ..
# Nếu có sửa Backend:
pytest -q backend/tests
```

### Bước 2 — Đồng bộ `main` mới nhất để tránh lệch nhánh
```bash
git fetch origin
git rebase origin/main
```
*(Nếu lỡ có conflict, mở file sửa xong -> `git add <file>` -> `git rebase --continue`. Nếu rối, gõ `git rebase --abort` rồi nhắn Nhật/Phúc hỗ trợ).*

### Bước 3 — Push nhánh cá nhân lên GitHub & mở Pull Request
```bash
git push -u origin HEAD
```
- Lên trang GitHub của repo -> bấm **`Compare & pull request`**.
- Điền đầy đủ **Checklist PR** có sẵn.
- Đợi **GitHub Actions CI (`Verify 20-Table MySQL 8.0 & FastAPI Backend` + `Verify React + TypeScript Frontend Build`)** chạy báo tích xanh **PASS**.

### Bước 4 — Review chéo & Merge vào `main`
- **Không tự mở PR rồi tự bấm Merge ngay mà không ai biết:** Cần ít nhất **1 thành viên khác** (ưu tiên Nhóm trưởng **Phúc**, Backend Lead **Nhật**, hoặc Chủ repo **Tuấn**) xem qua và bấm **Approve**.
- Khi cả **CI đã xanh** và **đã có Approve**, chọn chế độ **`Squash and merge`** (hoặc `Create a merge commit`) để gộp sạch vào `main`, sau đó bấm **`Delete branch`** trên GitHub cho gọn kho code.

---

## 6. Hướng dẫn bật Khóa bảo vệ nhánh `main` trên GitHub (Dành cho Chủ Repo `ngotuan06`)

Để GitHub tự động chặn mọi lệnh push nhầm lên `main` từ phía server, **Tuấn (`ngotuan06`)** thực hiện 1 lần duy nhất (mất 1 phút):

1. Mở `https://github.com/ngotuan06/Assignment-2-database/settings/rules` -> bấm **`New ruleset`** -> **`New branch ruleset`**.
2. **Ruleset Name:** điền `Protect main` -> đổi **Enforcement status** sang **`Active`**.
3. Mục **Target branches:** bấm **`Add target`** -> chọn **`Include default branch` (`main`)**.
4. Tích chọn các ô bảo vệ sau:
   - [x] **Restrict deletions**
   - [x] **Block force pushes**
   - [x] **Require a pull request before merging** -> đặt *Required approvals* = **`1`**
   - [x] **Require status checks to pass** -> bấm *Add checks* và thêm 2 job:
     - `Verify 20-Table MySQL 8.0 & FastAPI Backend`
     - `Verify React + TypeScript Frontend Build`
5. Bấm **`Create`** ở cuối trang là hoàn tất! Đồng thời vào `Settings -> Collaborators -> Add people` để mời đủ 4 thành viên còn lại vào repo.
