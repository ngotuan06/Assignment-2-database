-- Mục 2.4.2: Hàm tính tổng số tháng kinh nghiệm thực tế của CV (có gộp khoảng trùng)
-- Phụ trách: Phạm Nguyễn Nhật Minh (2452764)
-- Chạy kiểm tra: bash scripts/run_member_sql.sh m4_minh

USE recruitment_db;

DELIMITER $$

DROP FUNCTION IF EXISTS fn_CalculateResumeExperienceMonths$$
CREATE FUNCTION fn_CalculateResumeExperienceMonths(
    p_ResumeID INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_resume_exists INT DEFAULT 0;
    DECLARE v_start         DATE DEFAULT NULL;
    DECLARE v_end           DATE DEFAULT NULL;
    DECLARE v_merged_start  DATE DEFAULT NULL;
    DECLARE v_merged_end    DATE DEFAULT NULL;
    DECLARE v_total_months  INT DEFAULT 0;
    DECLARE v_done          INT DEFAULT 0;

    DECLARE cur_work_exp CURSOR FOR
        SELECT Start_Date, COALESCE(End_Date, CURDATE())
        FROM WORK_EXPERIENCE
        WHERE ResumeID = p_ResumeID
        ORDER BY Start_Date ASC, COALESCE(End_Date, CURDATE()) ASC;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- 1. Kiểm tra tham số đầu vào
    IF p_ResumeID IS NULL OR p_ResumeID <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] p_ResumeID must be a positive integer.';
    END IF;

    SELECT COUNT(*) INTO v_resume_exists
    FROM RESUME
    WHERE ResumeID = p_ResumeID;

    IF v_resume_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Resume does not exist.';
    END IF;

    -- 2. Duyệt từng giai đoạn làm việc và gộp các khoảng thời gian chồng lấp/liền kề
    OPEN cur_work_exp;

    exp_loop: LOOP
        FETCH cur_work_exp INTO v_start, v_end;
        IF v_done = 1 THEN
            LEAVE exp_loop;
        END IF;

        IF v_end < v_start THEN
            ITERATE exp_loop;
        END IF;

        IF v_merged_start IS NULL THEN
            SET v_merged_start = v_start;
            SET v_merged_end   = v_end;
        ELSEIF v_start <= DATE_ADD(v_merged_end, INTERVAL 1 DAY) THEN
            IF v_end > v_merged_end THEN
                SET v_merged_end = v_end;
            END IF;
        ELSE
            SET v_total_months = v_total_months + TIMESTAMPDIFF(
                MONTH,
                v_merged_start,
                DATE_ADD(v_merged_end, INTERVAL 1 DAY)
            );
            SET v_merged_start = v_start;
            SET v_merged_end   = v_end;
        END IF;
    END LOOP;

    CLOSE cur_work_exp;

    IF v_merged_start IS NOT NULL THEN
        SET v_total_months = v_total_months + TIMESTAMPDIFF(
            MONTH,
            v_merged_start,
            DATE_ADD(v_merged_end, INTERVAL 1 DAY)
        );
    END IF;

    RETURN GREATEST(v_total_months, 0);
END$$

DROP PROCEDURE IF EXISTS sp_Test_m4_minh$$
CREATE PROCEDURE sp_Test_m4_minh()
BEGIN
    DECLARE v_months_r1 INT DEFAULT 0;
    DECLARE v_months_r4 INT DEFAULT 0;
    DECLARE v_caught    INT DEFAULT 0;
    DECLARE v_err_msg   VARCHAR(255) DEFAULT NULL;

    CREATE TEMPORARY TABLE IF NOT EXISTS _m4_minh_test_results (
        TestID   INT AUTO_INCREMENT PRIMARY KEY,
        TestName VARCHAR(160) NOT NULL,
        Expected VARCHAR(60)  NOT NULL,
        Actual   VARCHAR(180) NOT NULL,
        Verdict  VARCHAR(10)  NOT NULL
    );
    TRUNCATE TABLE _m4_minh_test_results;

    -- Test 1: ResumeID = 1 có 2 giai đoạn giao nhau 6 tháng -> gộp còn 33 tháng
    SET v_months_r1 = fn_CalculateResumeExperienceMonths(1);
    INSERT INTO _m4_minh_test_results (TestName, Expected, Actual, Verdict)
    VALUES (
        '2.4.2 Merge overlapping periods for ResumeID = 1',
        '33 months',
        CONCAT(v_months_r1, ' months'),
        IF(v_months_r1 = 33, 'PASS', 'FAIL')
    );

    -- Test 2: ResumeID = 4 (2021-06-01 .. 2025-05-31) -> 48 tháng
    SET v_months_r4 = fn_CalculateResumeExperienceMonths(4);
    INSERT INTO _m4_minh_test_results (TestName, Expected, Actual, Verdict)
    VALUES (
        '2.4.2 Compute full duration for ResumeID = 4',
        '48 months',
        CONCAT(v_months_r4, ' months'),
        IF(v_months_r4 = 48, 'PASS', 'FAIL')
    );

    -- Test 3 & 4: Negative validations (bọc CONTINUE HANDLER)
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;

        SET v_caught = 0; SET v_err_msg = NULL;
        SET v_months_r1 = fn_CalculateResumeExperienceMonths(-5);
        INSERT INTO _m4_minh_test_results (TestName, Expected, Actual, Verdict)
        VALUES (
            '2.4.2 Reject negative p_ResumeID',
            '[VALIDATION]%',
            COALESCE(v_err_msg, 'NO_ERROR'),
            IF(v_caught = 1 AND v_err_msg LIKE '[VALIDATION]%', 'PASS', 'FAIL')
        );

        SET v_caught = 0; SET v_err_msg = NULL;
        SET v_months_r1 = fn_CalculateResumeExperienceMonths(9999);
        INSERT INTO _m4_minh_test_results (TestName, Expected, Actual, Verdict)
        VALUES (
            '2.4.2 Reject non-existent p_ResumeID',
            '[NOT_FOUND]%',
            COALESCE(v_err_msg, 'NO_ERROR'),
            IF(v_caught = 1 AND v_err_msg LIKE '[NOT_FOUND]%', 'PASS', 'FAIL')
        );
    END;

    SELECT TestID, TestName, Expected, Actual, Verdict FROM _m4_minh_test_results;
    DROP TEMPORARY TABLE IF EXISTS _m4_minh_test_results;
END$$

DELIMITER ;

CALL sp_Test_m4_minh();
DROP PROCEDURE IF EXISTS sp_Test_m4_minh;
