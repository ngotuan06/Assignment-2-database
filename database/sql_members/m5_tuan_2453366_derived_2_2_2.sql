-- ============================================================================
-- MODULE ĐỘC LẬP 5 — THÂN NGÔ TUẤN (MSSV: 2453366)
-- MỤC 2.2.2: TRIGGER TÍNH TOÁN 1 CHUỖI THUỘC TÍNH DẪN XUẤT (DERIVED ATTRIBUTE B -> A)
-- Database: recruitment_db (20 bảng chuẩn theo Final.drawio — database/sql_base/01_schema_chot.sql)
-- Lệnh tự kiểm thử độc lập (chạy trong Codespace hoặc máy cá nhân):
--   bash scripts/run_member_sql.sh m5_tuan
-- ============================================================================
-- YÊU CẦU ĐÚNG TRỌNG TÂM task.docx MỤC 2.2.2 (KHÔNG LÀM THỪA, KHÔNG ĐỤNG LOGIC MỤC 2.4.2):
--   "2.2.2 Choose ONE derived attribute and write trigger(s) to compute its value:
--    Identify which DML operations affect the value of this derived attribute.
--    Write the trigger(s) to calculate/update this attribute.
--    Note: If the trigger that computes attribute A depends on another derived
--    attribute B, then B must be computed first."
--
-- CHUỖI THUỘC TÍNH DẪN XUẤT ĐƯỢC CHỌN (TRÊN `JOB_POSTING` -> `COMPANY` -> `INDUSTRY`):
--   - Thuộc tính dẫn xuất trung gian B: `COMPANY.Open_Positions` (số tin `JOB_POSTING`
--     có `Status = 'Active'` của công ty đó).
--   - Thuộc tính dẫn xuất đích A (phụ thuộc B): `INDUSTRY.JobCount` (tổng số tin đang mở
--     của ngành = `SUM(COMPANY.Open_Positions)` của các công ty có `MainIndustryID` đó).
--   -> Lý do chọn cặp B -> A này:
--      (1) Cả `Open_Positions` và `JobCount` đều là thuộc tính nét đứt (derived) trên `Final.drawio`.
--      (2) Đáp ứng trực tiếp lưu ý bắt buộc "tính B trước, rồi mới tính A từ B" trong `task.docx`.
--      (3) Tự động kích hoạt ngay khi chạy Thêm/Sửa/Xóa `JOB_POSTING` ở Màn hình 3.1 & 3.2!
--      (4) Không bị trùng lặp logic với hàm tính tháng kinh nghiệm `WORK_EXPERIENCE` của Minh (Mục 2.4.2).
--
-- PHÂN TÍCH THAO TÁC DML ẢNH HƯỞNG (ĐƯA VÀO BÁO CÁO):
--   - `AFTER INSERT ON JOB_POSTING`: Nếu tin mới có `Status = 'Active'` -> tăng `Open_Positions` (B)
--     của `NEW.CompanyID`, sau đó tính lại `INDUSTRY.JobCount` (A) của `MainIndustryID`.
--   - `AFTER UPDATE ON JOB_POSTING`: Khi đổi `Status` (ví dụ 'Active' <-> 'Closed') hoặc đổi `CompanyID`
--     -> tính lại `Open_Positions` (B) cho công ty cũ/mới trước, rồi tính lại `INDUSTRY.JobCount` (A).
--   - `AFTER DELETE ON JOB_POSTING`: Nếu xóa tin đang `'Active'` -> giảm/tính lại `Open_Positions` (B),
--     rồi cập nhật `INDUSTRY.JobCount` (A).
--   - (Kèm `AFTER UPDATE ON COMPANY` nếu `NEW.MainIndustryID <> OLD.MainIndustryID` thì đồng bộ lại
--     `JobCount` cho cả ngành cũ và ngành mới).
--
-- QUY TẮC ĐẶT TÊN:
--   - Tiền tố `trg_2_2_2_...` và luôn có `DROP TRIGGER IF EXISTS ...` phía trước.
-- ============================================================================

USE recruitment_db;

DELIMITER $$

-- TODO (Tuấn - 2453366): Cài đặt bộ Trigger `trg_2_2_2_job_after_insert`,
-- `trg_2_2_2_job_after_update`, `trg_2_2_2_job_after_delete` (và `trg_2_2_2_company_after_update`
-- nếu đổi `MainIndustryID`) tính B (`COMPANY.Open_Positions`) trước, A (`INDUSTRY.JobCount`) sau.


-- ============================================================================
-- KHU VỰC TEST AN TOÀN CỦA TUẤN (LƯU Ý DỌN SẠCH DỮ LIỆU TẠM SAU KHI TEST)
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_Test_m5_tuan$$
CREATE PROCEDURE sp_Test_m5_tuan()
BEGIN
    -- TODO (Tuấn - 2453366): Viết kịch bản INSERT 1 tin 'Active' cho CompanyID = 1 ->
    -- kiểm tra COMPANY.Open_Positions tăng từ 2 lên 3 (B) và INDUSTRY.JobCount (IndustryID = 1)
    -- tăng từ 3 lên 4 (A) -> DELETE tin tạm để khôi phục dữ liệu gốc.
    SELECT 'm5_tuan template loaded cleanly' AS Status;
END$$

DELIMITER ;

CALL sp_Test_m5_tuan();
