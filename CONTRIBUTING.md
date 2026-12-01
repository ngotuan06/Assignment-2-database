# Quy tắc làm việc trên GitHub (Nhóm 2)

## 1. Phạm vi sửa file của từng thành viên

Để tránh xung đột (conflict) khi ghép code, mỗi người chỉ sửa đúng phần của mình. Thư mục `database/sql_base/` đã chốt chung, nếu cần chỉnh sửa phải nhắn nhóm thống nhất trước.

| Thành viên | File / Thư mục phụ trách |
| :--- | :--- |
| Phúc (`2452999`) | `database/sql_members/m1_phuc_2452999_queries_2_3.sql` |
| Nam (`2452788`) | `database/sql_members/m2_nam_2452788_triggers_2_2_1.sql` |
| Nhật (`2412466`) | `database/sql_members/m3_nhat_2412466_*.sql`, `backend/` |
| Minh (`2452764`) | `database/sql_members/m4_minh_2452764_fn_2_4_2.sql`, `frontend/src/components/Screen32_JobList/`, `frontend/src/components/Screen33_AnalyticsAndFunctions/` |
| Tuấn (`2453366`) | `database/sql_members/m5_tuan_2453366_derived_2_2_2.sql`, `frontend/src/components/Screen31_JobForm/` |

Giữ nguyên tên Procedure/Function và thứ tự tham số đầu vào đã khai báo sẵn trong file mẫu để Backend và Frontend gọi không bị lỗi.

## 2. Quy tắc tạo nhánh (Branch)

- Không commit hoặc push trực tiếp lên `main`, không dùng `git push --force` lên `main`.
- Mỗi người tạo nhánh riêng từ `main` trước khi làm:

```bash
git checkout main
git pull origin main
git checkout -b feat/<ten>-<phan-viec>
```

Ví dụ: `feat/phuc-queries-2.3`, `feat/nam-trigger-2.2.1`, `feat/minh-ui-3.2`, `feat/tuan-ui-3.1`.

## 3. Quy tắc Commit

- Viết commit ngắn gọn theo dạng `<loại>: <nội dung>` (loại gồm: `feat`, `fix`, `docs`, `test`, `refactor`, `chore`, `ci`).
  - Ví dụ: `feat: viet trigger kiem tra nop don APPLICATION`
  - Ví dụ: `fix(ui): sua loi hien thi muc luong man hinh 3.2`
- Không commit file `.env`, `node_modules/`, `dist/`, `__pycache__/` hoặc file nén `.zip`.
- Lưu ý MySQL 8.0: hàm `CREATE FUNCTION` cần có `READS SQL DATA`; chuỗi lỗi trong `SIGNAL SQLSTATE '45000'` tối đa 128 ký tự và bắt đầu bằng `[VALIDATION] `, `[FORBIDDEN] `, `[NOT_FOUND] ` hoặc `[CONFLICT] `; các lệnh cố tình gây lỗi để test cần đặt trong `CONTINUE HANDLER`.

## 4. Quy trình tạo Pull Request & Merge

1. Chạy kiểm tra trước khi đẩy code:
   ```bash
   bash scripts/run_member_sql.sh <mã_của_bạn>
   # Nếu có sửa Frontend: cd frontend && npm run build
   # Nếu có sửa Backend : pytest -q backend/tests
   ```
2. Cập nhật `main` mới nhất vào nhánh đang làm để xử lý conflict (nếu có) tại máy:
   ```bash
   git fetch origin
   git rebase origin/main
   ```
3. Đẩy nhánh lên và tạo Pull Request vào `main`:
   ```bash
   git push -u origin HEAD
   ```
4. Điều kiện để Merge vào `main`:
   - GitHub Actions chạy pass cả 2 bước kiểm tra (SQL/Backend & Frontend build).
   - Có ít nhất **1 thành viên khác** xem qua và bấm **Approve**.
   - Dùng **Squash and merge** rồi xóa nhánh phụ sau khi đã gộp xong.

## 5. Cài đặt khóa nhánh `main` trên GitHub (dành cho chủ repo `ngotuan06`)

Vào `Settings` -> `Rules` -> `New ruleset` -> `New branch ruleset`:
- Đặt tên `Protect main`, chuyển trạng thái sang **Active**, phần Target chọn **Include default branch (`main`)**.
- Bật: **Block force pushes**, **Require a pull request before merging** (Required approvals = `1`), và **Require status checks to pass** (chọn 2 check của GitHub Actions).
