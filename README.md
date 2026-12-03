# Assignment 2 — Hệ Cơ sở Dữ liệu (CO2013)

Đề tài: **Hệ thống Tuyển dụng Trực tuyến (`recruitment_db` — 20 bảng)**  
Lớp `CC03` — Nhóm 2 | GVHD: Thầy Dương Huỳnh Anh Đức

## Thành viên & Phân công

| Thành viên | MSSV | Phần phụ trách | Mã chạy SQL |
| :--- | :---: | :--- | :---: |
| Nguyễn Đình Phúc *(Nhóm trưởng)* | 2452999 | Mục 1.1 (Schema) & Mục 2.3 (2 thủ tục `SELECT`), tổng hợp báo cáo | `m1_phuc` |
| Nguyễn Hoài Nam | 2452788 | Mục 1.2 (Dữ liệu mẫu) & Mục 2.2.1 (Trigger ràng buộc trên `APPLICATION`) | `m2_nam` |
| Huỳnh Minh Nhật | 2412466 | Mục 2.1 (SP thêm/sửa/xóa `JOB_POSTING`), Mục 2.4.1 (Hàm chấm điểm), Backend API | `m3_nhat` |
| Phạm Nguyễn Nhật Minh | 2452764 | Mục 2.4.2 (Hàm tính tháng kinh nghiệm CV), Giao diện 3.2 & 3.3 | `m4_minh` |
| Thân Ngô Tuấn | 2453366 | Mục 2.2.2 (Trigger thuộc tính dẫn xuất `Open_Positions -> JobCount`), Giao diện 3.1 | `m5_tuan` |

## Chạy bằng GitHub Codespaces

1. Trên GitHub, bấm **`<> Code`** -> tab **`Codespaces`** -> **`Create codespace on main`**.
2. Đợi Codespace tự cài đặt môi trường và khởi tạo sẵn MySQL 8.0 (`recruitment_db`).
3. Các lệnh sử dụng trong Terminal:

```bash
# Chạy nạp lại CSDL và kiểm tra phần SQL của từng người (hoặc 'all' để chạy tất cả)
bash scripts/run_member_sql.sh m1_phuc

# Chạy Backend FastAPI (cổng 8000 - xem API tại /docs)
make dev-backend

# Chạy Frontend React (cổng 5173)
make dev-frontend
```

> Để xem bảng MySQL trực tiếp trên VS Code trong Codespace: mở mục **Database** ở thanh bên trái, kết nối tới `Host: db`, `Port: 3306`, `User: root`, `Password: root1234`, `Database: recruitment_db`.

## Cấu trúc thư mục

- `database/sql_base/`: Tạo bảng (20 bảng theo `docs/Final.drawio`) và dữ liệu mẫu dùng chung.
- `database/sql_members/`: File SQL làm việc riêng của từng thành viên.
- `backend/`: FastAPI kết nối MySQL 8.0.
- `frontend/`: Giao diện React + Vite cho tuyển dụng, đơn ứng tuyển và thống kê đánh giá.
- `docs/`: Sơ đồ `Final.drawio` và đề bài `task.docx`.

Trước khi tạo nhánh, commit và gộp code, xem quy định chung tại [CONTRIBUTING.md](CONTRIBUTING.md).
