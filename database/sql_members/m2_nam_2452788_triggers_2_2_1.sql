-- ============================================================================
-- MODULE ĐỘC LẬP 2 — NGUYỄN HOÀI NAM (MSSV: 2452788)
-- MỤC 2.2.1: TRIGGER KIỂM TRA 1 RÀNG BUỘC NGHIỆP VỤ LIÊN BẢNG (BUSINESS CONSTRAINT)
-- Database: recruitment_db (20 bảng chuẩn theo Final.drawio — database/sql_base/01_schema_chot.sql)
-- Lệnh tự kiểm thử độc lập (chạy trong Codespace hoặc máy cá nhân):
--   bash scripts/run_member_sql.sh m2_nam
-- ============================================================================
-- YÊU CẦU ĐÚNG TRỌNG TÂM task.docx MỤC 2.2.1 (KHÔNG LÀM THỪA):
--   "2.2.1 Specify ONE business constraint of the application that requires a trigger
--    for validation: Identify which DML operations (INSERT, UPDATE, DELETE) may lead
--    to violations of this constraint. Write the trigger(s) to enforce the constraint."
--
-- RÀNG BUỘC NGHIỆP VỤ ĐƯỢC CHỌN (TRÊN BẢNG `APPLICATION`):
--   "Ứng viên chỉ được nộp/duy trì đơn ứng tuyển vào tin tuyển dụng đang mở
--    (`JOB_POSTING.Status = 'Active'`), đồng thời một ứng viên (dù sở hữu nhiều CV
--    trong bảng `RESUME`) không được có 2 đơn đang hoạt động (`Status <> 'Withdrawn'`)
--    cho cùng một `JobID` và không được đổi `ResumeID` sang CV của ứng viên khác."
--
-- PHÂN TÍCH THAO TÁC DML GÂY VI PHẠM (ĐƯA VÀO BÁO CÁO):
--   1. INSERT trên `APPLICATION`: CÓ THỂ VI PHẠM (nộp vào tin Draft/Paused/Closed/Expired,
--      hoặc ứng viên dùng CV thứ 2 để nộp trùng vào cùng 1 công việc đang có đơn mở).
--   2. UPDATE trên `APPLICATION`: CÓ THỂ VI PHẠM (khôi phục đơn từ 'Withdrawn' sang trạng thái
--      hoạt động khi ứng viên đã có đơn khác mở, đổi `JobID` sang tin đã đóng, hoặc đổi
--      `ResumeID` sang CV thuộc `CandidateID` khác).
--   3. DELETE trên `APPLICATION`: KHÔNG GÂY VI PHẠM ràng buộc này.
--
-- QUY TẮC BẮT BUỘC:
--   - KHÔNG viết lại Trigger cho các ràng buộc đơn bảng đã khai báo trong CREATE TABLE.
--   - Mọi câu `SIGNAL SQLSTATE '45000'` bắt buộc `<= 128` ký tự và bắt đầu bằng 1 trong 4 nhãn:
--     `[VALIDATION] `, `[FORBIDDEN] `, `[NOT_FOUND] `, `[CONFLICT] `.
--   - Đặt tên Trigger: `trg_2_2_1_application_before_insert` và `trg_2_2_1_application_before_update`.
-- ============================================================================

USE recruitment_db;

DELIMITER $$

-- TODO (Nam - 2452788): Cài đặt 2 Trigger `trg_2_2_1_application_before_insert`
-- và `trg_2_2_1_application_before_update` trên bảng `APPLICATION` tại đây.


-- ============================================================================
-- KHU VỰC TEST AN TOÀN CỦA NAM (RULE 6: BỌC LỆNH LỖI TRONG CONTINUE HANDLER)
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_Test_m2_nam$$
CREATE PROCEDURE sp_Test_m2_nam()
BEGIN
    DECLARE v_caught  INT DEFAULT 0;
    DECLARE v_err_msg VARCHAR(255) DEFAULT NULL;

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        SET v_caught = 1;
    END;

    -- TODO (Nam - 2452788): Bỏ comment các ca test dưới đây sau khi viết xong Trigger:
    -- Ca 1: Nộp đơn vào tin đã Closed (JobID = 7) -> phải bị chặn
    -- SET v_caught = 0; SET v_err_msg = NULL;
    -- INSERT INTO APPLICATION (JobID, ResumeID, Status) VALUES (7, 1, 'Submitted');
    -- SELECT '2.2.1 Block apply to Closed job' AS TestCase, IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict, v_err_msg AS Message;

    -- Ca 2: Candidate 1 đã nộp JobID = 1 bằng ResumeID = 1, nay nộp tiếp bằng ResumeID = 2 -> phải bị chặn
    -- SET v_caught = 0; SET v_err_msg = NULL;
    -- INSERT INTO APPLICATION (JobID, ResumeID, Status) VALUES (1, 2, 'Submitted');
    -- SELECT '2.2.1 Block duplicate active apply via 2nd CV' AS TestCase, IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict, v_err_msg AS Message;

    SELECT 'm2_nam template loaded cleanly' AS Status;
END$$

DELIMITER ;

CALL sp_Test_m2_nam();
