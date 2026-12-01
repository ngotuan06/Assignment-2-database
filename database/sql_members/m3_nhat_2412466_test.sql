-- ============================================================================
-- MODULE ĐỘC LẬP 3 — BỘ TEST ĐỘC LẬP CHO PHẦN CỦA HUỲNH MINH NHẬT (2412466)
-- Kiểm chứng Mục 2.1 (sp_Insert/Update/DeleteJobPosting) và Mục 2.4.1
-- (fn_CalculateCandidateJobMatchScore) trên CSDL 20 bảng chuẩn Final.drawio
-- mà KHÔNG cần đợi m1, m2, m4, m5!
-- ============================================================================

USE recruitment_db;

DELIMITER $$

DROP PROCEDURE IF EXISTS sp_TestModuleNhat$$
CREATE PROCEDURE sp_TestModuleNhat()
BEGIN
    DECLARE v_new_job_id  INT DEFAULT 0;
    DECLARE v_title_after VARCHAR(300) DEFAULT NULL;
    DECLARE v_addr_after  VARCHAR(500) DEFAULT NULL;
    DECLARE v_cat_cnt     INT DEFAULT 0;
    DECLARE v_exists_cnt  INT DEFAULT 0;
    DECLARE v_score_match INT DEFAULT 0;
    DECLARE v_score_other INT DEFAULT 0;

    CREATE TEMPORARY TABLE IF NOT EXISTS _nhat_test_results (
        TestID      INT AUTO_INCREMENT PRIMARY KEY,
        SectionCode VARCHAR(20)  NOT NULL,
        TestName    VARCHAR(180) NOT NULL,
        Expected    VARCHAR(120) NOT NULL,
        Actual      VARCHAR(255) NOT NULL,
        Verdict     VARCHAR(10)  NOT NULL
    );
    TRUNCATE TABLE _nhat_test_results;

    -- ========================================================================
    -- TESTS 1..4: Negative Insert validations (isolated CONTINUE HANDLER)
    -- ========================================================================
    BEGIN
        DECLARE v_caught  INT DEFAULT 0;
        DECLARE v_err_msg VARCHAR(255) DEFAULT NULL;

        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;

        -- TEST 1: Insert blocks empty Work_Address
        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_InsertJobPosting(
            1, 7, 'Valid Backend Title', 'Junior', 15000000, 25000000, '   ', 0,
            'Full-time', 'Mon-Fri', NOW(), 'Active', 'Valid job description', 'Req', 4
        );
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_InsertJobPosting blocks blank Work_Address', '[VALIDATION]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[VALIDATION]%', 'PASS', 'FAIL'));

        -- TEST 2: Insert blocks Cross-Company Employer (Employer #7 of Comp #1 posting for Comp #2)
        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_InsertJobPosting(
            2, 7, 'Cross Company Post', 'Junior', 15000000, 25000000, 'Quận 7, TP.HCM', 0,
            'Full-time', 'Mon-Fri', NOW(), 'Active', 'Valid job description', 'Req', 4
        );
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_InsertJobPosting blocks Employer from another Company', '[FORBIDDEN]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[FORBIDDEN]%', 'PASS', 'FAIL'));

        -- TEST 3: Insert blocks unverified Employer license (Employer #12 of Comp #5 has Pending license)
        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_InsertJobPosting(
            5, 12, 'Unverified Employer Post', 'Junior', 15000000, 25000000, 'Ba Đình, Hà Nội', 0,
            'Full-time', 'Mon-Fri', NOW(), 'Active', 'Valid job description', 'Req', 4
        );
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_InsertJobPosting blocks Employer with Pending license', '[FORBIDDEN]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[FORBIDDEN]%', 'PASS', 'FAIL'));

        -- TEST 4: Insert blocks non-negotiable SalaryMin > SalaryMax
        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_InsertJobPosting(
            1, 7, 'Invalid Salary Job', 'Junior', 35000000, 20000000, 'TP. Thủ Đức, TP.HCM', 0,
            'Full-time', 'Mon-Fri', NOW(), 'Active', 'Valid job description', 'Req', 4
        );
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_InsertJobPosting blocks SalaryMin > SalaryMax', '[VALIDATION]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[VALIDATION]%', 'PASS', 'FAIL'));
    END;

    -- ========================================================================
    -- TESTS 5..6: Positive Insert & Update (NO CONTINUE HANDLER so errors surface!)
    -- ========================================================================
    -- TEST 5: Valid Insert succeeds cleanly across JOB_POSTING + JOB_IN_CATEGORY
    CALL sp_InsertJobPosting(
        1, 7, 'Nhat Module Demo Backend Job', 'Mid-level', 25000000, 42000000,
        'Lô T2 Đường D1, Khu Công nghệ cao, TP.HCM', 0, 'Full-time', 'Thứ 2 - Thứ 6',
        NOW(), 'Active', 'Build FastAPI services on recruitment_db', 'Python, MySQL, FastAPI', 4
    );
    SELECT MAX(JobID) INTO v_new_job_id FROM JOB_POSTING WHERE Title = 'Nhat Module Demo Backend Job';
    SELECT COUNT(*) INTO v_cat_cnt FROM JOB_IN_CATEGORY WHERE JobID = v_new_job_id AND CategoryID = 4;
    INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
    VALUES ('2.1', 'sp_InsertJobPosting creates JOB_POSTING + JOB_IN_CATEGORY atomically',
            'JobID > 0 & Cat4 = 1',
            CONCAT('JobID=', COALESCE(v_new_job_id, 0), ', Cat4=', v_cat_cnt),
            IF(COALESCE(v_new_job_id, 0) > 0 AND v_cat_cnt = 1, 'PASS', 'FAIL'));

    -- TEST 6: Valid Update modifies Title, Work_Address, Status & CategoryID=6 cleanly
    CALL sp_UpdateJobPosting(
        v_new_job_id, 7, 'Nhat Module Demo Job Updated', 'Senior', 30000000, 50000000,
        'Đà Nẵng Software Park, Hải Châu, Đà Nẵng', 0, 'Full-time', 'Linh hoạt',
        'Paused', 'Updated FastAPI & MySQL 8.0 description', 'Python 3.11+', 6
    );
    SELECT Title, Work_Address INTO v_title_after, v_addr_after FROM JOB_POSTING WHERE JobID = v_new_job_id;
    SELECT COUNT(*) INTO v_cat_cnt FROM JOB_IN_CATEGORY WHERE JobID = v_new_job_id AND CategoryID = 6;
    INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
    VALUES ('2.1', 'sp_UpdateJobPosting updates Title, Work_Address & CategoryID=6 cleanly',
            'Updated Title + Cat6 = 1',
            CONCAT(COALESCE(v_title_after, 'NULL'), ' | Cat6=', v_cat_cnt),
            IF(v_title_after = 'Nhat Module Demo Job Updated' AND v_cat_cnt = 1 AND v_addr_after LIKE 'Đà Nẵng%', 'PASS', 'FAIL'));

    -- ========================================================================
    -- TEST 7: Update conflict when reverting job with applications back to 'Draft'
    -- ========================================================================
    BEGIN
        DECLARE v_caught  INT DEFAULT 0;
        DECLARE v_err_msg VARCHAR(255) DEFAULT NULL;

        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;

        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_UpdateJobPosting(
            1, 7, 'Backend Software Engineer (Python / FastAPI / MySQL)', 'Mid-level',
            22000000, 38000000, 'Lô T2 Đường D1, Khu Công nghệ cao, TP. Thủ Đức, TP. Hồ Chí Minh',
            0, 'Full-time', 'Thứ 2 - Thứ 6', 'Draft',
            'Phát triển hệ thống Backend tuyển dụng trực tuyến.', 'Python/FastAPI', 4
        );
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_UpdateJobPosting blocks reverting job with applications to Draft', '[CONFLICT]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[CONFLICT]%', 'PASS', 'FAIL'));
    END;

    -- ========================================================================
    -- TEST 8: Positive Delete removes clean job (0 candidate applications)
    -- ========================================================================
    CALL sp_DeleteJobPosting(v_new_job_id, 7);
    SELECT COUNT(*) INTO v_exists_cnt FROM JOB_POSTING WHERE JobID = v_new_job_id;
    INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
    VALUES ('2.1', 'sp_DeleteJobPosting removes clean job with 0 applications', '0 remaining',
            CAST(v_exists_cnt AS CHAR), IF(v_exists_cnt = 0, 'PASS', 'FAIL'));

    -- ========================================================================
    -- TESTS 9..10: Negative Delete guards (applications & cross-company)
    -- ========================================================================
    BEGIN
        DECLARE v_caught  INT DEFAULT 0;
        DECLARE v_err_msg VARCHAR(255) DEFAULT NULL;

        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;

        -- TEST 9: Delete blocks removing Job #1 (already has candidate applications)
        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_DeleteJobPosting(1, 7);
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_DeleteJobPosting blocks deleting Job #1 with applications', '[CONFLICT]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[CONFLICT]%', 'PASS', 'FAIL'));

        -- TEST 10: Delete blocks cross-company Employer (Employer #7 on Company #2 Job #3)
        SET v_caught = 0; SET v_err_msg = NULL;
        CALL sp_DeleteJobPosting(3, 7);
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.1', 'sp_DeleteJobPosting blocks deleting job owned by another company', '[FORBIDDEN]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[FORBIDDEN]%', 'PASS', 'FAIL'));
    END;

    -- ========================================================================
    -- TEST 11: Positive Cursor Match Score (NO CONTINUE HANDLER!)
    -- ========================================================================
    SET v_score_match = fn_CalculateCandidateJobMatchScore(1, 1);
    SET v_score_other = fn_CalculateCandidateJobMatchScore(4, 1);
    INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
    VALUES ('2.4.1', 'fn_CalculateCandidateJobMatchScore ranks Python CV >= 85 & higher than React CV',
            'Cand1 >= 85 AND Cand1 > Cand4',
            CONCAT('Cand1=', v_score_match, ', Cand4=', v_score_other),
            IF(v_score_match >= 85 AND v_score_match > v_score_other, 'PASS', 'FAIL'));

    -- ========================================================================
    -- TEST 12: Negative Cursor Match Score validation
    -- ========================================================================
    BEGIN
        DECLARE v_caught  INT DEFAULT 0;
        DECLARE v_err_msg VARCHAR(255) DEFAULT NULL;

        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
        BEGIN
            GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
            SET v_caught = 1;
        END;

        SET v_caught = 0; SET v_err_msg = NULL;
        SET v_score_match = fn_CalculateCandidateJobMatchScore(-1, 1);
        INSERT INTO _nhat_test_results (SectionCode, TestName, Expected, Actual, Verdict)
        VALUES ('2.4.1', 'fn_CalculateCandidateJobMatchScore rejects negative CandidateID', '[VALIDATION]',
                COALESCE(v_err_msg, 'NO_ERROR'),
                IF(v_caught = 1 AND v_err_msg LIKE '[VALIDATION]%', 'PASS', 'FAIL'));
    END;
END$$

DELIMITER ;

CALL sp_TestModuleNhat();
SELECT TestID, SectionCode, TestName, Expected, Actual, Verdict FROM _nhat_test_results;
DROP TEMPORARY TABLE IF EXISTS _nhat_test_results;
DROP PROCEDURE IF EXISTS sp_TestModuleNhat;
