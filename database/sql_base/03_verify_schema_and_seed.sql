-- ASSIGNMENT 2 - DATABASE SYSTEMS (CO2013 - HCMUT) - CLASS CC03 - GROUP 2
-- FILE: database/sql_base/03_verify_schema_and_seed.sql
-- KIỂM CHỨNG TỰ ĐỘNG MỤC 1.1 (ĐÚNG 20 BẢNG THEO Final.drawio) & MỤC 1.2 (>= 5 DÒNG/BẢNG)

USE recruitment_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_VerifyBaseSchemaAndSeed$$
CREATE PROCEDURE sp_VerifyBaseSchemaAndSeed()
BEGIN
    DECLARE v_table_count     INT DEFAULT 0;
    DECLARE v_under5_count    INT DEFAULT 0;
    DECLARE v_caught          INT DEFAULT 0;

    CREATE TEMPORARY TABLE IF NOT EXISTS _base_audit (
        CheckID   INT AUTO_INCREMENT PRIMARY KEY,
        CheckName VARCHAR(180) NOT NULL,
        Details   VARCHAR(255) NOT NULL,
        Verdict   VARCHAR(10)  NOT NULL
    );
    TRUNCATE TABLE _base_audit;

    -- 1. Kiểm tra tổng số bảng vật lý = đúng 20 bảng theo Final.drawio (Tab 1: EERD Phan 4)
    SELECT COUNT(*) INTO v_table_count
    FROM information_schema.tables
    WHERE table_schema = 'recruitment_db'
      AND table_type = 'BASE TABLE';

    INSERT INTO _base_audit (CheckName, Details, Verdict)
    VALUES (
        '1.1 Total base tables matches Final.drawio EERD (expect 20)',
        CONCAT('actual_tables=', v_table_count),
        IF(v_table_count = 20, 'PASS', 'FAIL')
    );

    -- 2. Kiểm tra tất cả 20 bảng đều có >= 5 dòng dữ liệu mẫu có nghĩa (Mục 1.2)
    SELECT COUNT(*) INTO v_under5_count
    FROM (
        SELECT 'INDUSTRY' AS tbl, COUNT(*) AS cnt FROM INDUSTRY
        UNION ALL SELECT 'JOB_CATEGORY', COUNT(*) FROM JOB_CATEGORY
        UNION ALL SELECT 'SKILL', COUNT(*) FROM SKILL
        UNION ALL SELECT 'USER', COUNT(*) FROM `USER`
        UNION ALL SELECT 'USER_PHONE', COUNT(*) FROM USER_PHONE
        UNION ALL SELECT 'CANDIDATE', COUNT(*) FROM CANDIDATE
        UNION ALL SELECT 'COMPANY', COUNT(*) FROM COMPANY
        UNION ALL SELECT 'BRAND_PAGE', COUNT(*) FROM BRAND_PAGE
        UNION ALL SELECT 'EMPLOYER', COUNT(*) FROM EMPLOYER
        UNION ALL SELECT 'RESUME', COUNT(*) FROM RESUME
        UNION ALL SELECT 'WORK_EXPERIENCE', COUNT(*) FROM WORK_EXPERIENCE
        UNION ALL SELECT 'EDUCATION', COUNT(*) FROM EDUCATION
        UNION ALL SELECT 'JOB_POSTING', COUNT(*) FROM JOB_POSTING
        UNION ALL SELECT 'JOB_IN_CATEGORY', COUNT(*) FROM JOB_IN_CATEGORY
        UNION ALL SELECT 'JOB_SKILL', COUNT(*) FROM JOB_SKILL
        UNION ALL SELECT 'APPLICATION', COUNT(*) FROM APPLICATION
        UNION ALL SELECT 'INTERVIEW_SCHEDULE', COUNT(*) FROM INTERVIEW_SCHEDULE
        UNION ALL SELECT 'COMPANY_REVIEW', COUNT(*) FROM COMPANY_REVIEW
        UNION ALL SELECT 'FOLLOWS', COUNT(*) FROM FOLLOWS
        UNION ALL SELECT 'SAVES', COUNT(*) FROM SAVES
    ) AS row_counts
    WHERE cnt < 5;

    INSERT INTO _base_audit (CheckName, Details, Verdict)
    VALUES (
        '1.2 Every single table of the 20 tables has >= 5 sample rows',
        CONCAT('tables_under_5_rows=', v_under5_count),
        IF(v_under5_count = 0, 'PASS', 'FAIL')
    );

    -- 3. Kiểm tra các ràng buộc DDL trong CREATE TABLE hoạt động thật trên MySQL 8.0
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_caught = 1;

        -- 3a. Composite FK chặn Employer đăng tin cho công ty khác ngay ở CREATE TABLE
        SET v_caught = 0;
        INSERT INTO JOB_POSTING (
            CompanyID, EmployerID, Title, JobLevel, SalaryMin, SalaryMax,
            Work_Address, IsNegotiable, EmploymentType, Status, Description
        ) VALUES (
            2, 7, 'Cross Company DDL Test', 'Junior', 15000000, 25000000,
            'TP.HCM', 0, 'Full-time', 'Draft', 'Should be blocked by FK_JOB_Employer_Company'
        );
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 DDL Composite FK blocks cross-company Employer on JOB_POSTING',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3b. CHECK CK_JOB_Salary chặn SalaryMin > SalaryMax
        SET v_caught = 0;
        INSERT INTO JOB_POSTING (
            CompanyID, EmployerID, Title, JobLevel, SalaryMin, SalaryMax,
            Work_Address, IsNegotiable, EmploymentType, Status, Description
        ) VALUES (
            1, 7, 'Bad Salary DDL Test', 'Junior', 30000000, 15000000,
            'TP.HCM', 0, 'Full-time', 'Draft', 'Should be blocked by CK_JOB_Salary'
        );
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 DDL CHECK CK_JOB_Salary blocks SalaryMin > SalaryMax',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3c. Functional Unique Index chặn 1 ứng viên có 2 CV mặc định (Is_Default = 1)
        SET v_caught = 0;
        INSERT INTO RESUME (CandidateID, Title, Resume_Type, Is_Public, Is_Default)
        VALUES (1, 'Duplicate Default CV Test', 'Profile', 1, 1);
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 DDL Functional Index blocks 2nd Default Resume per Candidate',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3d. CHECK CK_REV_Rating chặn Rating ngoài 1..5
        SET v_caught = 0;
        INSERT INTO COMPANY_REVIEW (CandidateID, CompanyID, Title, Comment, Rating)
        VALUES (2, 1, 'Invalid Rating Test', 'Rating 6 must fail', 6);
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 DDL CHECK CK_REV_Rating blocks Rating outside 1..5',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3e. Disjoint specialization chặn Candidate (UserID=1) đăng ký thêm vai trò EMPLOYER
        SET v_caught = 0;
        INSERT INTO EMPLOYER (UserID, CompanyID, Work_Position, Business_License_Status)
        VALUES (1, 1, 'Test Disjoint Conflict', 'Pending');
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 Semantic Disjoint blocks Candidate UserID=1 in EMPLOYER',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3f. DAG Acyclicity chặn tạo vòng lặp INDUSTRY (#4 -> #1 -> #4)
        SET v_caught = 0;
        UPDATE INDUSTRY SET ParentID = 4 WHERE IndustryID = 1;
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 Semantic DAG blocks cyclic INDUSTRY ParentID',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3g. Verified Review Eligibility chặn ứng viên chưa từng ứng tuyển (#6 -> Company #2)
        SET v_caught = 0;
        INSERT INTO COMPANY_REVIEW (CandidateID, CompanyID, Title, Comment, Rating)
        VALUES (6, 2, 'Unverified Review', 'Should fail eligibility trigger', 5);
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 Semantic Review trigger blocks candidate who never applied',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));

        -- 3h. Interview Chronology chặn Schedule_Time <= Applied_Date
        SET v_caught = 0;
        INSERT INTO INTERVIEW_SCHEDULE (ApplicationID, Round_Number, Schedule_Time, Interview_Format)
        VALUES (1, 3, '2026-03-01 08:00:00', 'Online');
        INSERT INTO _base_audit (CheckName, Details, Verdict)
        VALUES ('1.1 Semantic Interview trigger blocks Schedule_Time <= Applied_Date',
                CONCAT('caught=', v_caught), IF(v_caught = 1, 'PASS', 'FAIL'));
    END;

    SELECT CheckID, CheckName, Details, Verdict FROM _base_audit;
    DROP TEMPORARY TABLE IF EXISTS _base_audit;
END$$

DELIMITER ;

CALL sp_VerifyBaseSchemaAndSeed();
DROP PROCEDURE IF EXISTS sp_VerifyBaseSchemaAndSeed;
