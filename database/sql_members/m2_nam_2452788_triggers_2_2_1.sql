-- Mục 2.2.1: Trigger kiểm tra ràng buộc nghiệp vụ trên APPLICATION
-- Phụ trách: Nguyễn Hoài Nam (2452788)
-- Ràng buộc:
--   1. Chỉ được nộp đơn vào tin đang mở (JOB_POSTING.Status = 'Active').
--   2. Một ứng viên không có 2 đơn đang hoạt động (Status <> 'Withdrawn') cho cùng 1 JobID
--      (kể cả khi dùng CV khác), và khi UPDATE không đổi ResumeID sang CV của ứng viên khác.

USE recruitment_db;

DELIMITER $$

-- TODO: Viết trg_2_2_1_application_before_insert và trg_2_2_1_application_before_update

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

    -- TODO: Thêm câu lệnh test kiểm tra trigger sau khi viết xong
    SELECT 'm2_nam loaded' AS Status;
END$$

DELIMITER ;

CALL sp_Test_m2_nam();
