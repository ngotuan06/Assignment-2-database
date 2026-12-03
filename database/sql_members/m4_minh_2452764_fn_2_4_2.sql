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
    DECLARE v_resume_exists INT DEFAULT 0;
    DECLARE v_start_date    DATE;
    DECLARE v_end_date      DATE;
    DECLARE v_today         DATE DEFAULT CURDATE();
    DECLARE v_start_ym      INT DEFAULT 0;
    DECLARE v_end_ym        INT DEFAULT 0;
    DECLARE v_cur_start_ym  INT DEFAULT 0;
    DECLARE v_cur_end_ym    INT DEFAULT 0;
    DECLARE v_has_interval  TINYINT(1) DEFAULT 0;
    DECLARE v_total_months  INT DEFAULT 0;
    DECLARE v_done          INT DEFAULT 0;

    DECLARE cur_exp CURSOR FOR
        SELECT Start_Date, COALESCE(End_Date, CURDATE())
        FROM WORK_EXPERIENCE
        WHERE ResumeID = p_ResumeID
        ORDER BY Start_Date ASC, COALESCE(End_Date, CURDATE()) ASC;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- 1. Validate tham số đầu vào & kiểm tra tồn tại trong RESUME
    IF p_ResumeID IS NULL OR p_ResumeID <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] p_ResumeID must be a positive integer.';
    END IF;

    SELECT COUNT(*) INTO v_resume_exists
    FROM RESUME
    WHERE ResumeID = p_ResumeID;

    IF v_resume_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Target ResumeID does not exist in RESUME.';
    END IF;

    -- 2. Duyệt CURSOR & gộp các khoảng thời gian chồng lấp theo tháng tuyệt đối (YEAR * 12 + MONTH)
    OPEN cur_exp;

    exp_loop: LOOP
        FETCH cur_exp INTO v_start_date, v_end_date;
        IF v_done = 1 THEN
            LEAVE exp_loop;
        END IF;

        -- Bỏ qua khoảng thời gian hoàn toàn ở tương lai; giới hạn End_Date vượt quá hôm nay
        IF v_start_date > v_today THEN
            ITERATE exp_loop;
        END IF;
        IF v_end_date > v_today THEN
            SET v_end_date = v_today;
        END IF;

        SET v_start_ym = YEAR(v_start_date) * 12 + MONTH(v_start_date);
        SET v_end_ym   = YEAR(v_end_date)   * 12 + MONTH(v_end_date);

        IF v_has_interval = 0 THEN
            SET v_cur_start_ym = v_start_ym;
            SET v_cur_end_ym   = v_end_ym;
            SET v_has_interval = 1;
        ELSEIF v_start_ym <= v_cur_end_ym THEN
            -- Chồng lấp hoặc chuyển việc trong cùng một tháng lịch -> gộp khoảng
            IF v_end_ym > v_cur_end_ym THEN
                SET v_cur_end_ym = v_end_ym;
            END IF;
        ELSE
            -- Khoảng rời rạc -> cộng dồn khoảng trước và mở khoảng mới
            SET v_total_months = v_total_months + (v_cur_end_ym - v_cur_start_ym + 1);
            SET v_cur_start_ym = v_start_ym;
            SET v_cur_end_ym   = v_end_ym;
        END IF;
    END LOOP;

    CLOSE cur_exp;

    IF v_has_interval = 1 THEN
        SET v_total_months = v_total_months + (v_cur_end_ym - v_cur_start_ym + 1);
    END IF;

    RETURN v_total_months;
END$$

-- ============================================================================
-- KHU VỰC TEST AN TOÀN CỦA MINH (RULE 6: BỌC LỆNH LỖI TRONG CONTINUE HANDLER)
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_Test_m4_minh$$
CREATE PROCEDURE sp_Test_m4_minh()
BEGIN
    DECLARE v_actual        INT DEFAULT -1;
    DECLARE v_temp_resume   INT DEFAULT 0;
    DECLARE v_caught        INT DEFAULT 0;
    DECLARE v_err_msg       VARCHAR(255) DEFAULT NULL;

    -- Test 1: ResumeID = 1 (2023-01..2024-06 & 2024-01..2025-09 -> gộp chuẩn 33 tháng)
    SET v_actual = fn_CalculateResumeExperienceMonths(1);
    SELECT '1. Resume #1 overlapping intervals (expect 33)' AS TestCase,
           v_actual AS ActualValue,
           IF(v_actual = 33, 'PASS', 'FAIL') AS Verdict;

    -- Test 2: ResumeID = 2 (2024-01-01..2024-12-31 -> 12 tháng)
    SET v_actual = fn_CalculateResumeExperienceMonths(2);
    SELECT '2. Resume #2 single year (expect 12)' AS TestCase,
           v_actual AS ActualValue,
           IF(v_actual = 12, 'PASS', 'FAIL') AS Verdict;

    -- Tạo CV tạm để test các edge cases (sẽ xóa sạch ngay sau khi test)
    INSERT INTO RESUME (CandidateID, Title, Resume_Type, Is_Public, Is_Default, Total_Years_Experience)
    VALUES (1, 'TEMP_TEST_M4_MINH', 'Profile', 0, 0, 0.0);
    SET v_temp_resume = LAST_INSERT_ID();

    -- Test 3: CV hợp lệ nhưng chưa có WORK_EXPERIENCE -> 0 tháng
    SET v_actual = fn_CalculateResumeExperienceMonths(v_temp_resume);
    SELECT '3. Resume with 0 WORK_EXPERIENCE rows (expect 0)' AS TestCase,
           v_actual AS ActualValue,
           IF(v_actual = 0, 'PASS', 'FAIL') AS Verdict;

    -- Test 4: Hai công việc chuyển tiếp trong cùng 1 tháng (06/2024) -> 12 tháng (không cộng đúp tháng 6)
    INSERT INTO WORK_EXPERIENCE (ResumeID, Exp_Order, Company_Name, Position, Start_Date, End_Date) VALUES
    (v_temp_resume, 1, 'Temp Co A', 'Dev', '2024-01-01', '2024-06-10'),
    (v_temp_resume, 2, 'Temp Co B', 'Dev', '2024-06-20', '2024-12-31');
    SET v_actual = fn_CalculateResumeExperienceMonths(v_temp_resume);
    SELECT '4. Same-month transition merge (expect 12)' AS TestCase,
           v_actual AS ActualValue,
           IF(v_actual = 12, 'PASS', 'FAIL') AS Verdict;

    -- Test 5: End_Date IS NULL (đang làm việc từ đầu tháng hiện tại -> 1 tháng)
    DELETE FROM WORK_EXPERIENCE WHERE ResumeID = v_temp_resume;
    INSERT INTO WORK_EXPERIENCE (ResumeID, Exp_Order, Company_Name, Position, Start_Date, End_Date) VALUES
    (v_temp_resume, 1, 'Temp Co Current', 'Dev', DATE_FORMAT(CURDATE(), '%Y-%m-01'), NULL);
    SET v_actual = fn_CalculateResumeExperienceMonths(v_temp_resume);
    SELECT '5. End_Date IS NULL current month (expect 1)' AS TestCase,
           v_actual AS ActualValue,
           IF(v_actual = 1, 'PASS', 'FAIL') AS Verdict;

    -- Dọn sạch dữ liệu test tạm
    DELETE FROM RESUME WHERE ResumeID = v_temp_resume;

    -- Test 6: Reject NULL p_ResumeID
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;
        SET v_caught = 0;
        SET v_err_msg = NULL;
        SET v_actual = fn_CalculateResumeExperienceMonths(NULL);
        SELECT '6. Reject NULL p_ResumeID' AS TestCase,
               v_err_msg AS ActualValue,
               IF(v_caught = 1 AND v_err_msg LIKE '[VALIDATION]%', 'PASS', 'FAIL') AS Verdict;
    END;

    -- Test 7: Reject p_ResumeID <= 0
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;
        SET v_caught = 0;
        SET v_err_msg = NULL;
        SET v_actual = fn_CalculateResumeExperienceMonths(0);
        SELECT '7. Reject p_ResumeID = 0' AS TestCase,
               v_err_msg AS ActualValue,
               IF(v_caught = 1 AND v_err_msg LIKE '[VALIDATION]%', 'PASS', 'FAIL') AS Verdict;
    END;

    -- Test 8: Reject missing p_ResumeID = 9999
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;
        SET v_caught = 0;
        SET v_err_msg = NULL;
        SET v_actual = fn_CalculateResumeExperienceMonths(9999);
        SELECT '8. Reject missing p_ResumeID = 9999' AS TestCase,
               v_err_msg AS ActualValue,
               IF(v_caught = 1 AND v_err_msg LIKE '[NOT_FOUND]%', 'PASS', 'FAIL') AS Verdict;
    END;
END$$

DELIMITER ;

CALL sp_Test_m4_minh();
