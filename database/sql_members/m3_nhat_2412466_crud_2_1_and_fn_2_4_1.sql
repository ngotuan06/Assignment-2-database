-- ============================================================================
-- MODULE ĐỘC LẬP 3 (HOÀN CHỈNH 100%) — HUỲNH MINH NHẬT (MSSV: 2412466)
-- MỤC 2.1: 3 STORED PROCEDURES CRUD TRÊN BẢNG TRỌNG TÂM `JOB_POSTING`
-- MỤC 2.4.1: STORED FUNCTION DÙNG CURSOR `fn_CalculateCandidateJobMatchScore`
-- Database: recruitment_db (20 bảng chuẩn theo Final.drawio — database/sql_base/01_schema_chot.sql)
-- Lệnh tự kiểm thử độc lập (chạy trong Codespace hoặc máy cá nhân):
--   bash scripts/run_member_sql.sh m3_nhat
-- ============================================================================

USE recruitment_db;

DELIMITER $$

-- ============================================================================
-- MỤC 2.1.1 — INSERT STORED PROCEDURE CHO `JOB_POSTING`
-- Tác giả: Huỳnh Minh Nhật (2412466)
-- Khớp chính xác các thuộc tính của JOB_POSTING & BELONGS_TO trên Final.drawio
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_InsertJobPosting$$
CREATE PROCEDURE sp_InsertJobPosting(
    IN p_CompanyID      INT,
    IN p_EmployerID     INT,
    IN p_Title          VARCHAR(300),
    IN p_JobLevel       VARCHAR(50),
    IN p_SalaryMin      DECIMAL(15, 2),
    IN p_SalaryMax      DECIMAL(15, 2),
    IN p_Work_Address   VARCHAR(500),
    IN p_IsNegotiable   TINYINT(1),
    IN p_EmploymentType VARCHAR(50),
    IN p_WorkingHours   VARCHAR(100),
    IN p_Posted_Date    DATETIME,
    IN p_Status         VARCHAR(20),
    IN p_Description    TEXT,
    IN p_Requirement    TEXT,
    IN p_CategoryID     INT
)
BEGIN
    DECLARE v_company_exists INT DEFAULT 0;
    DECLARE v_emp_company_id INT DEFAULT NULL;
    DECLARE v_emp_acc_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_emp_lic_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_cat_exists     INT DEFAULT 0;
    DECLARE v_new_job_id     INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- 1. Kiểm tra COMPANY tồn tại
    SELECT COUNT(*) INTO v_company_exists
    FROM COMPANY
    WHERE CompanyID = p_CompanyID;

    IF v_company_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Target CompanyID does not exist.';
    END IF;

    -- 2. Kiểm tra EMPLOYER tồn tại, tài khoản Active, giấy phép Verified và đúng công ty
    SELECT e.CompanyID, u.Account_Status, e.Business_License_Status
    INTO v_emp_company_id, v_emp_acc_status, v_emp_lic_status
    FROM EMPLOYER e
    INNER JOIN `USER` u ON e.UserID = u.UserID
    WHERE e.UserID = p_EmployerID;

    IF v_emp_company_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Employer account does not exist.';
    END IF;

    IF v_emp_acc_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Employer user account must be Active.';
    END IF;

    IF v_emp_lic_status <> 'Verified' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Employer Business_License_Status must be Verified before posting.';
    END IF;

    IF v_emp_company_id <> p_CompanyID THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Employer cannot publish job postings for another company.';
    END IF;

    -- 3. Kiểm tra dữ liệu đầu vào & miền giá trị của JOB_POSTING
    IF p_Title IS NULL OR CHAR_LENGTH(TRIM(p_Title)) < 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Job posting Title must contain at least 3 non-whitespace characters.';
    END IF;

    IF p_Work_Address IS NULL OR TRIM(p_Work_Address) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Work_Address is required and cannot be blank.';
    END IF;

    IF p_Description IS NULL OR TRIM(p_Description) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Job Description is required and cannot be blank.';
    END IF;

    IF p_IsNegotiable IS NOT NULL AND p_IsNegotiable NOT IN (0, 1) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] IsNegotiable must be 0 or 1.';
    END IF;

    IF COALESCE(NULLIF(TRIM(p_Status), ''), 'Active') NOT IN ('Draft', 'Active', 'Paused', 'Closed', 'Expired') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Invalid Status. Allowed: Draft, Active, Paused, Closed, Expired.';
    END IF;

    IF COALESCE(NULLIF(TRIM(p_JobLevel), ''), 'Junior') NOT IN ('Intern', 'Fresher', 'Junior', 'Mid-level', 'Senior', 'Leader', 'Manager', 'Director') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Invalid JobLevel value.';
    END IF;

    IF COALESCE(NULLIF(TRIM(p_EmploymentType), ''), 'Full-time') NOT IN ('Full-time', 'Part-time', 'Contract', 'Internship', 'Freelance') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Invalid EmploymentType value.';
    END IF;

    IF COALESCE(p_IsNegotiable, 0) = 0 THEN
        IF p_SalaryMin IS NULL OR p_SalaryMax IS NULL OR p_SalaryMin <= 0 OR p_SalaryMin > p_SalaryMax THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] Non-negotiable salary must satisfy 0 < SalaryMin <= SalaryMax.';
        END IF;
    ELSE
        IF (p_SalaryMin IS NOT NULL AND p_SalaryMin < 0)
           OR (p_SalaryMax IS NOT NULL AND p_SalaryMax < 0)
           OR (p_SalaryMin IS NOT NULL AND p_SalaryMax IS NOT NULL AND p_SalaryMin > p_SalaryMax) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] Negotiable salary bounds must satisfy 0 <= SalaryMin <= SalaryMax.';
        END IF;
    END IF;

    -- Tham gia toàn phần (=) vào quan hệ BELONGS_TO trên EERD: bắt buộc gắn ít nhất 1 CategoryID hợp lệ
    IF p_CategoryID IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Primary CategoryID is required (total participation in BELONGS_TO).';
    END IF;

    SELECT COUNT(*) INTO v_cat_exists
    FROM JOB_CATEGORY
    WHERE CategoryID = p_CategoryID;

    IF v_cat_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Target CategoryID does not exist in JOB_CATEGORY.';
    END IF;

    -- 4. Giao dịch nguyên tử chèn JOB_POSTING + liên kết JOB_IN_CATEGORY
    START TRANSACTION;

    INSERT INTO JOB_POSTING (
        CompanyID, EmployerID, Title, JobLevel, SalaryMin, SalaryMax,
        Work_Address, IsNegotiable, EmploymentType, WorkingHours,
        Posted_Date, Status, Description, Requirement, Applicant_Count
    ) VALUES (
        p_CompanyID,
        p_EmployerID,
        TRIM(p_Title),
        COALESCE(NULLIF(TRIM(p_JobLevel), ''), 'Junior'),
        p_SalaryMin,
        p_SalaryMax,
        TRIM(p_Work_Address),
        COALESCE(p_IsNegotiable, 0),
        COALESCE(NULLIF(TRIM(p_EmploymentType), ''), 'Full-time'),
        p_WorkingHours,
        COALESCE(p_Posted_Date, NOW()),
        COALESCE(NULLIF(TRIM(p_Status), ''), 'Active'),
        TRIM(p_Description),
        p_Requirement,
        0
    );

    SET v_new_job_id = LAST_INSERT_ID();

    INSERT INTO JOB_IN_CATEGORY (JobID, CategoryID)
    VALUES (v_new_job_id, p_CategoryID);

    COMMIT;

    SELECT v_new_job_id AS job_id;
END$$

-- ============================================================================
-- MỤC 2.1.2 — UPDATE STORED PROCEDURE CHO `JOB_POSTING`
-- Tác giả: Huỳnh Minh Nhật (2412466)
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_UpdateJobPosting$$
CREATE PROCEDURE sp_UpdateJobPosting(
    IN p_JobID          INT,
    IN p_EmployerID     INT,
    IN p_Title          VARCHAR(300),
    IN p_JobLevel       VARCHAR(50),
    IN p_SalaryMin      DECIMAL(15, 2),
    IN p_SalaryMax      DECIMAL(15, 2),
    IN p_Work_Address   VARCHAR(500),
    IN p_IsNegotiable   TINYINT(1),
    IN p_EmploymentType VARCHAR(50),
    IN p_WorkingHours   VARCHAR(100),
    IN p_Status         VARCHAR(20),
    IN p_Description    TEXT,
    IN p_Requirement    TEXT,
    IN p_CategoryID     INT
)
BEGIN
    DECLARE v_job_company_id INT DEFAULT NULL;
    DECLARE v_emp_company_id INT DEFAULT NULL;
    DECLARE v_emp_acc_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_emp_lic_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_cat_exists     INT DEFAULT 0;
    DECLARE v_app_count      INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    -- 1. Kiểm tra tin tuyển dụng tồn tại
    SELECT CompanyID INTO v_job_company_id
    FROM JOB_POSTING
    WHERE JobID = p_JobID;

    IF v_job_company_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Target JobID does not exist.';
    END IF;

    -- 2. Kiểm tra quyền sở hữu công ty và trạng thái Employer
    SELECT e.CompanyID, u.Account_Status, e.Business_License_Status
    INTO v_emp_company_id, v_emp_acc_status, v_emp_lic_status
    FROM EMPLOYER e
    INNER JOIN `USER` u ON e.UserID = u.UserID
    WHERE e.UserID = p_EmployerID;

    IF v_emp_company_id IS NULL OR v_emp_company_id <> v_job_company_id THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] You cannot modify a job posting owned by another company.';
    END IF;

    IF v_emp_acc_status <> 'Active' OR v_emp_lic_status <> 'Verified' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Employer account must be Active with Verified license.';
    END IF;

    -- 3. Kiểm tra dữ liệu cập nhật & xung đột nghiệp vụ
    IF p_Title IS NULL OR CHAR_LENGTH(TRIM(p_Title)) < 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Job posting Title must contain at least 3 non-whitespace characters.';
    END IF;

    IF p_Work_Address IS NULL OR TRIM(p_Work_Address) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Work_Address cannot be empty.';
    END IF;

    IF p_Description IS NULL OR TRIM(p_Description) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Job Description cannot be empty.';
    END IF;

    IF p_IsNegotiable IS NOT NULL AND p_IsNegotiable NOT IN (0, 1) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] IsNegotiable must be 0 or 1.';
    END IF;

    IF p_Status IS NULL OR p_Status NOT IN ('Draft', 'Active', 'Paused', 'Closed', 'Expired') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Invalid Status. Allowed: Draft, Active, Paused, Closed, Expired.';
    END IF;

    -- Ràng buộc nghiệp vụ khi sửa: Tin đã có hồ sơ ứng tuyển không được lùi ngược về trạng thái nháp 'Draft'
    SELECT COUNT(*) INTO v_app_count
    FROM APPLICATION
    WHERE JobID = p_JobID;

    IF v_app_count > 0 AND p_Status = 'Draft' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[CONFLICT] Cannot revert job Status to Draft after receiving candidate applications.';
    END IF;

    IF p_JobLevel IS NOT NULL AND TRIM(p_JobLevel) <> ''
       AND p_JobLevel NOT IN ('Intern', 'Fresher', 'Junior', 'Mid-level', 'Senior', 'Leader', 'Manager', 'Director') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Invalid JobLevel value.';
    END IF;

    IF p_EmploymentType IS NOT NULL AND TRIM(p_EmploymentType) <> ''
       AND p_EmploymentType NOT IN ('Full-time', 'Part-time', 'Contract', 'Internship', 'Freelance') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Invalid EmploymentType value.';
    END IF;

    IF COALESCE(p_IsNegotiable, 0) = 0 THEN
        IF p_SalaryMin IS NULL OR p_SalaryMax IS NULL OR p_SalaryMin <= 0 OR p_SalaryMin > p_SalaryMax THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] Non-negotiable salary must satisfy 0 < SalaryMin <= SalaryMax.';
        END IF;
    ELSE
        IF (p_SalaryMin IS NOT NULL AND p_SalaryMin < 0)
           OR (p_SalaryMax IS NOT NULL AND p_SalaryMax < 0)
           OR (p_SalaryMin IS NOT NULL AND p_SalaryMax IS NOT NULL AND p_SalaryMin > p_SalaryMax) THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] Negotiable salary bounds must satisfy 0 <= SalaryMin <= SalaryMax.';
        END IF;
    END IF;

    IF p_CategoryID IS NOT NULL THEN
        SELECT COUNT(*) INTO v_cat_exists
        FROM JOB_CATEGORY
        WHERE CategoryID = p_CategoryID;

        IF v_cat_exists = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[NOT_FOUND] Specified CategoryID does not exist in JOB_CATEGORY.';
        END IF;
    END IF;

    START TRANSACTION;

    UPDATE JOB_POSTING
    SET Title          = TRIM(p_Title),
        JobLevel       = COALESCE(NULLIF(TRIM(p_JobLevel), ''), JobLevel),
        SalaryMin      = p_SalaryMin,
        SalaryMax      = p_SalaryMax,
        Work_Address   = TRIM(p_Work_Address),
        IsNegotiable   = COALESCE(p_IsNegotiable, 0),
        EmploymentType = COALESCE(NULLIF(TRIM(p_EmploymentType), ''), EmploymentType),
        WorkingHours   = COALESCE(p_WorkingHours, WorkingHours),
        Status         = p_Status,
        Description    = TRIM(p_Description),
        Requirement    = p_Requirement
    WHERE JobID = p_JobID;

    IF p_CategoryID IS NOT NULL THEN
        DELETE FROM JOB_IN_CATEGORY WHERE JobID = p_JobID;
        INSERT INTO JOB_IN_CATEGORY (JobID, CategoryID) VALUES (p_JobID, p_CategoryID);
    END IF;

    COMMIT;

    SELECT p_JobID AS job_id;
END$$

-- ============================================================================
-- MỤC 2.1.3 — DELETE STORED PROCEDURE CHO `JOB_POSTING`
-- Tác giả: Huỳnh Minh Nhật (2412466)
-- Chính sách xóa nghiệp vụ (theo yêu cầu task.docx Mục 2.1):
--   - MỤC ĐÍCH XÓA: Cho phép HR dọn dẹp các tin nháp ('Draft') hoặc tin vừa tạo nhầm
--     thông tin khi chưa phát sinh bất kỳ hồ sơ ứng tuyển nào để giữ CSDL sạch.
--   - CHO PHÉP XÓA khi đồng thời thỏa:
--       (1) Tài khoản Employer thuộc đúng công ty sở hữu tin, đang 'Active' & 'Verified';
--       (2) Chưa có bất kỳ đơn `APPLICATION` nào gắn với `JobID` (kể cả 'Withdrawn').
--           Khi xóa, các liên kết phụ thuộc (`JOB_IN_CATEGORY`, `JOB_SKILL`, `SAVES`)
--           tự động dọn sạch nhờ `ON DELETE CASCADE`.
--   - CẤM XÓA khi đã có >= 1 `APPLICATION`: bảo toàn lịch sử ứng tuyển & lịch phỏng vấn;
--     hướng dẫn HR cập nhật `Status = 'Closed'` thay vì xóa vật lý.
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_DeleteJobPosting$$
CREATE PROCEDURE sp_DeleteJobPosting(
    IN p_JobID      INT,
    IN p_EmployerID INT
)
BEGIN
    DECLARE v_job_company_id INT DEFAULT NULL;
    DECLARE v_emp_company_id INT DEFAULT NULL;
    DECLARE v_emp_acc_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_emp_lic_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_app_count      INT DEFAULT 0;

    SELECT CompanyID INTO v_job_company_id
    FROM JOB_POSTING
    WHERE JobID = p_JobID;

    IF v_job_company_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Job posting to delete does not exist.';
    END IF;

    SELECT e.CompanyID, u.Account_Status, e.Business_License_Status
    INTO v_emp_company_id, v_emp_acc_status, v_emp_lic_status
    FROM EMPLOYER e
    INNER JOIN `USER` u ON e.UserID = u.UserID
    WHERE e.UserID = p_EmployerID;

    IF v_emp_company_id IS NULL OR v_emp_company_id <> v_job_company_id THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] You cannot delete a job posting owned by another company.';
    END IF;

    IF v_emp_acc_status <> 'Active' OR v_emp_lic_status <> 'Verified' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Employer account must be Active with Verified license.';
    END IF;

    SELECT COUNT(*) INTO v_app_count
    FROM APPLICATION
    WHERE JobID = p_JobID;

    IF v_app_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[CONFLICT] Cannot delete job with candidate applications; set Status to Closed instead.';
    END IF;

    DELETE FROM JOB_POSTING
    WHERE JobID = p_JobID;

    SELECT p_JobID AS deleted_job_id;
END$$

-- ============================================================================
-- MỤC 2.4.1 — STORED FUNCTION DÙNG CURSOR: CHẤM ĐIỂM ĐỘ PHÙ HỢP ỨNG VIÊN - VIỆC LÀM
-- Tác giả: Huỳnh Minh Nhật (2412466)
-- Thỏa đầy đủ rubric task.docx Mục 2.4:
--   - Khai báo `READS SQL DATA` (tương thích MySQL 8.0 binary logging)
--   - Kiểm tra tham số đầu vào `p_CandidateID` và `p_JobID` chặt chẽ
--   - Dùng `CURSOR` + `LOOP` + `IF / ELSEIF / ELSE` duyệt qua `JOB_SKILL` + `SKILL`:
--       + Điểm kỹ năng (tối đa 60đ) theo trọng số `RequiredLevel`:
--         Expert=4, Advanced=3, Intermediate=2, Beginner=1
--         đối chiếu hồ sơ ứng viên (`CANDIDATE`, `RESUME`, `WORK_EXPERIENCE`)
--       + Điểm kinh nghiệm (tối đa 20đ): `CANDIDATE.Years_Of_Experience` vs `JobLevel`
--       + Điểm kỳ vọng lương (tối đa 20đ): `Wage_Min/Wage_Max` vs `SalaryMin/SalaryMax`
-- ============================================================================
DROP FUNCTION IF EXISTS fn_CalculateCandidateJobMatchScore$$
CREATE FUNCTION fn_CalculateCandidateJobMatchScore(
    p_CandidateID INT,
    p_JobID       INT
)
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE v_cand_exists    INT DEFAULT 0;
    DECLARE v_job_exists     INT DEFAULT 0;
    DECLARE v_cand_exp       DECIMAL(4, 1) DEFAULT 0.0;
    DECLARE v_wage_min       DECIMAL(15, 2) DEFAULT NULL;
    DECLARE v_wage_max       DECIMAL(15, 2) DEFAULT NULL;
    DECLARE v_job_level      VARCHAR(50) DEFAULT NULL;
    DECLARE v_sal_min        DECIMAL(15, 2) DEFAULT NULL;
    DECLARE v_sal_max        DECIMAL(15, 2) DEFAULT NULL;
    DECLARE v_is_negotiable  TINYINT(1) DEFAULT 0;
    DECLARE v_profile_corpus LONGTEXT DEFAULT '';

    DECLARE v_skill_name     VARCHAR(100) DEFAULT '';
    DECLARE v_req_level      VARCHAR(30) DEFAULT '';
    DECLARE v_weight         INT DEFAULT 0;
    DECLARE v_total_weight   INT DEFAULT 0;
    DECLARE v_matched_weight INT DEFAULT 0;
    DECLARE v_done           INT DEFAULT 0;

    DECLARE v_skill_score    INT DEFAULT 0;
    DECLARE v_exp_score      INT DEFAULT 0;
    DECLARE v_salary_score   INT DEFAULT 0;
    DECLARE v_req_min_years  DECIMAL(4, 1) DEFAULT 0.0;
    DECLARE v_final_score    INT DEFAULT 0;

    DECLARE cur_job_skills CURSOR FOR
        SELECT s.SkillName, js.RequiredLevel
        FROM JOB_SKILL js
        INNER JOIN SKILL s ON js.SkillID = s.SkillID
        WHERE js.JobID = p_JobID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

    -- 1. Validate tham số đầu vào
    IF p_CandidateID IS NULL OR p_CandidateID <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] p_CandidateID must be a positive integer.';
    END IF;

    IF p_JobID IS NULL OR p_JobID <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] p_JobID must be a positive integer.';
    END IF;

    SELECT COUNT(*) INTO v_cand_exists FROM CANDIDATE WHERE UserID = p_CandidateID;
    IF v_cand_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Candidate does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_job_exists FROM JOB_POSTING WHERE JobID = p_JobID;
    IF v_job_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[NOT_FOUND] Job posting does not exist.';
    END IF;

    -- 2. Truy vấn dữ liệu ứng viên, CV và tin tuyển dụng
    SELECT Years_Of_Experience, Wage_Min, Wage_Max
    INTO v_cand_exp, v_wage_min, v_wage_max
    FROM CANDIDATE
    WHERE UserID = p_CandidateID;

    SELECT JobLevel, SalaryMin, SalaryMax, IsNegotiable
    INTO v_job_level, v_sal_min, v_sal_max, v_is_negotiable
    FROM JOB_POSTING
    WHERE JobID = p_JobID;

    SELECT LOWER(CONCAT_WS(' ',
        COALESCE((SELECT Expected_Position FROM CANDIDATE WHERE UserID = p_CandidateID), ''),
        COALESCE((SELECT GROUP_CONCAT(CONCAT_WS(' ', r.Title, COALESCE(r.Summary, ''), COALESCE(r.Certifications, '')) SEPARATOR ' ')
                  FROM RESUME r WHERE r.CandidateID = p_CandidateID), ''),
        COALESCE((SELECT GROUP_CONCAT(CONCAT_WS(' ', w.Position, COALESCE(w.Description, '')) SEPARATOR ' ')
                  FROM WORK_EXPERIENCE w INNER JOIN RESUME r ON w.ResumeID = r.ResumeID
                  WHERE r.CandidateID = p_CandidateID), '')
    )) INTO v_profile_corpus;

    -- 3. Duyệt CURSOR kỹ năng yêu cầu (tối đa 60 điểm)
    OPEN cur_job_skills;

    skill_loop: LOOP
        FETCH cur_job_skills INTO v_skill_name, v_req_level;
        IF v_done = 1 THEN
            LEAVE skill_loop;
        END IF;

        IF v_req_level = 'Expert' THEN
            SET v_weight = 4;
        ELSEIF v_req_level = 'Advanced' THEN
            SET v_weight = 3;
        ELSEIF v_req_level = 'Intermediate' THEN
            SET v_weight = 2;
        ELSE
            SET v_weight = 1;
        END IF;

        SET v_total_weight = v_total_weight + v_weight;

        IF LOCATE(LOWER(v_skill_name), v_profile_corpus) > 0 THEN
            SET v_matched_weight = v_matched_weight + v_weight;
        END IF;
    END LOOP;

    CLOSE cur_job_skills;

    IF v_total_weight = 0 THEN
        SET v_skill_score = 45;
    ELSE
        SET v_skill_score = ROUND((v_matched_weight * 60.0) / v_total_weight);
    END IF;

    -- 4. Điểm tương thích kinh nghiệm theo JobLevel (tối đa 20 điểm)
    IF v_job_level = 'Intern' THEN
        SET v_req_min_years = 0.0;
    ELSEIF v_job_level = 'Fresher' THEN
        SET v_req_min_years = 0.5;
    ELSEIF v_job_level = 'Junior' THEN
        SET v_req_min_years = 1.0;
    ELSEIF v_job_level = 'Mid-level' THEN
        SET v_req_min_years = 2.0;
    ELSEIF v_job_level IN ('Senior', 'Leader') THEN
        SET v_req_min_years = 3.0;
    ELSE
        SET v_req_min_years = 5.0;
    END IF;

    IF v_cand_exp >= v_req_min_years THEN
        SET v_exp_score = 20;
    ELSEIF (v_cand_exp + 1.0) >= v_req_min_years THEN
        SET v_exp_score = 12;
    ELSE
        SET v_exp_score = 5;
    END IF;

    -- 5. Điểm tương thích mức lương kỳ vọng (tối đa 20 điểm)
    IF v_is_negotiable = 1 OR v_wage_min IS NULL OR v_sal_max IS NULL THEN
        SET v_salary_score = 18;
    ELSEIF v_sal_max >= v_wage_min AND (v_wage_max IS NULL OR COALESCE(v_sal_min, 0) <= v_wage_max) THEN
        SET v_salary_score = 20;
    ELSEIF v_sal_max >= (v_wage_min * 0.85) THEN
        SET v_salary_score = 10;
    ELSE
        SET v_salary_score = 4;
    END IF;

    SET v_final_score = v_skill_score + v_exp_score + v_salary_score;
    IF v_final_score > 100 THEN
        SET v_final_score = 100;
    ELSEIF v_final_score < 0 THEN
        SET v_final_score = 0;
    END IF;

    RETURN v_final_score;
END$$

DELIMITER ;
