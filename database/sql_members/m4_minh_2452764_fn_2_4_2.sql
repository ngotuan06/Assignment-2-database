-- ============================================================================
-- MODULE ĐỘC LẬP 4 — PHẠM NGUYỄN NHẬT MINH (MSSV: 2452764)
-- MỤC 2.4.2: STORED FUNCTION DÙNG CURSOR GỘP KHOẢNG THỜI GIAN KINH NGHIỆM CV
-- Database: recruitment_db (20 bảng chuẩn theo Final.drawio — database/sql_base/01_schema_chot.sql)
-- Lệnh tự kiểm thử độc lập (chạy trong Codespace hoặc máy cá nhân):
--   bash scripts/run_member_sql.sh m4_minh
-- ============================================================================
-- Yêu cầu đề bài (task.docx Mục 2.4 & Rules):
--   1. Bắt buộc khai báo `READS SQL DATA` trước `BEGIN` (tránh ERROR 1418 trên MySQL 8.0).
--   2. Validate đầu vào `p_ResumeID`:
--      - `p_ResumeID IS NULL OR p_ResumeID <= 0` -> SIGNAL `[VALIDATION] ...` (<= 128 ký tự)
--      - Không tồn tại trong `RESUME` -> SIGNAL `[NOT_FOUND] ...` (<= 128 ký tự)
--   3. Dùng `CURSOR` đọc `Start_Date, COALESCE(End_Date, CURDATE())` từ bảng `WORK_EXPERIENCE`
--      theo thứ tự `ORDER BY Start_Date ASC, COALESCE(End_Date, CURDATE()) ASC`.
--   4. Dùng `LOOP` + `IF / ELSEIF / ELSE` gộp các khoảng thời gian chồng lấp (Interval Merging)
--      để không cộng trùng số tháng khi ứng viên làm 2 công việc song song:
--      -> Dữ liệu mẫu `ResumeID = 1` có 2 dòng `2023-01-01..2024-06-30` (18 tháng) và
--         `2024-01-01..2025-09-30` (21 tháng): cộng thô là 39 tháng, gộp chuẩn trả về 33 tháng!
-- ============================================================================

USE recruitment_db;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_CalculateResumeExperienceMonths$$
CREATE FUNCTION fn_CalculateResumeExperienceMonths(
    p_ResumeID INT
)
RETURNS INT
READS SQL DATA
BEGIN
    -- TODO (Minh - 2452764): Cài đặt validation + CURSOR + LOOP + IF/ELSEIF gộp khoảng thời gian
    RETURN 0;
END$$

-- ============================================================================
-- KHU VỰC TEST AN TOÀN CỦA MINH (RULE 6: BỌC LỆNH LỖI TRONG CONTINUE HANDLER)
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_Test_m4_minh$$
CREATE PROCEDURE sp_Test_m4_minh()
BEGIN
    DECLARE v_months_r1 INT DEFAULT 0;
    DECLARE v_caught    INT DEFAULT 0;
    DECLARE v_err_msg   VARCHAR(255) DEFAULT NULL;

    SET v_months_r1 = fn_CalculateResumeExperienceMonths(1);
    SELECT 'Resume #1 Merged Months (Expect 33 after implemented)' AS TestCase, v_months_r1 AS ActualMonths;

    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;
        -- TODO (Minh - 2452764): Bỏ comment để test bắt lỗi p_ResumeID không tồn tại sau khi code xong:
        -- SET v_months_r1 = fn_CalculateResumeExperienceMonths(9999);
        -- SELECT 'Reject missing ResumeID' AS TestCase, IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict, v_err_msg AS Message;
    END;
END$$

DELIMITER ;

CALL sp_Test_m4_minh();
