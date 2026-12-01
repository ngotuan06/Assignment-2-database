## Thông tin Thành viên & Phần việc

- **Họ tên & MSSV:** <!-- Ví dụ: Nguyễn Hoài Nam - 2452788 -->
- **Mã thành viên:** <!-- m1_phuc | m2_nam | m3_nhat | m4_minh | m5_tuan -->
- **Mục đề bài thực hiện (`task.docx`):** <!-- Ví dụ: Mục 2.2.1 / Mục 2.3 / Mục 2.4.2 + Màn hình 3.2 -->

## Tóm tắt thay đổi

- 
- 

## Checklist Bắt buộc Trước khi Review & Merge vào `main`

- [ ] **Đúng ranh giới file:** Chỉ sửa đúng file SQL / thư mục UI thuộc phần việc được giao (không tự ý sửa `database/sql_base/*` khi chưa thống nhất cả nhóm).
- [ ] **Không thêm bảng/chức năng đã bỏ:** Bám sát đúng sơ đồ **20 bảng** trong `docs/Final.drawio` và **3 màn hình `3.1`, `3.2`, `3.3`** của `task.docx`.
- [ ] **Giữ nguyên chữ ký khóa cứng:** Không tự ý đổi tên Procedure/Function, thứ tự tham số `IN` hoặc tên cột trả về đã chốt.
- [ ] **Chuẩn MySQL 8.0:** Mọi hàm có `READS SQL DATA`; mọi `SIGNAL SQLSTATE '45000'` bắt đầu bằng `[VALIDATION] `, `[FORBIDDEN] `, `[NOT_FOUND] `, hoặc `[CONFLICT] ` và dài `<= 128` ký tự; các câu lệnh test lỗi bọc trong `CONTINUE HANDLER`.
- [ ] **Đã tự chạy test xanh trên Codespace:**
  - `bash scripts/run_member_sql.sh <mã_của_bạn>` in ra `[OK] Completed target ... cleanly on recruitment_db.`
  - Nếu sửa Backend: `pytest -q backend/tests` pass.
  - Nếu sửa Frontend: `cd frontend && npm run build` pass 0 lỗi TypeScript.
- [ ] **Đã đồng bộ `main` mới nhất:** Đã chạy `git fetch origin && git rebase origin/main` (0 xung đột) và GitHub Actions CI trên PR đã xanh.
