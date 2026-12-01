-- Mục 2.4.2: Hàm tính tổng số tháng kinh nghiệm thực tế của CV (có gộp khoảng trùng)
-- Phụ trách: Phạm Nguyễn Nhật Minh (2452764)

USE recruitment_db;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_CalculateResumeExperienceMonths$$
CREATE FUNCTION fn_CalculateResumeExperienceMonths(
    p_ResumeID INT
)
RETURNS INT
READS SQL DATA
BEGIN
    -- TODO: Kiểm tra p_ResumeID hợp lệ, dùng CURSOR duyệt WORK_EXPERIENCE theo Start_Date tăng dần
    -- và gộp các khoảng thời gian chồng lấp (trên dữ liệu mẫu ResumeID = 1 kỳ vọng ra 33 tháng).
    RETURN 0;
END$$

DROP PROCEDURE IF EXISTS sp_Test_m4_minh$$
CREATE PROCEDURE sp_Test_m4_minh()
BEGIN
    DECLARE v_months INT DEFAULT 0;
    SET v_months = fn_CalculateResumeExperienceMonths(1);
    SELECT v_months AS Resume1_Months;
END$$

DELIMITER ;

CALL sp_Test_m4_minh();
