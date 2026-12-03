-- Mục 2.2.1: Trigger kiểm tra ràng buộc nghiệp vụ trên APPLICATION
-- Phụ trách: Nguyễn Hoài Nam (2452788)
-- Chạy kiểm tra: bash scripts/run_member_sql.sh m2_nam
-- Thao tác DML ảnh hưởng: INSERT và UPDATE trên APPLICATION (DELETE chỉ xóa đơn nên không vi phạm).
-- Ràng buộc:
--   1. Chỉ được nộp đơn (hoặc chuyển sang/kích hoạt lại đơn) vào tin đang mở (JOB_POSTING.Status = 'Active').
--   2. Một ứng viên không có 2 đơn đang hoạt động (Status <> 'Withdrawn') cho cùng 1 JobID
--      (kể cả khi dùng CV khác), và khi UPDATE không đổi ResumeID sang CV của ứng viên khác.

USE recruitment_db;

DELIMITER $$

-- TRIGGER 1: BEFORE INSERT ON APPLICATION
DROP TRIGGER IF EXISTS trg_2_2_1_application_before_insert$$
CREATE TRIGGER trg_2_2_1_application_before_insert
BEFORE INSERT ON APPLICATION
FOR EACH ROW
BEGIN
    DECLARE v_job_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_candidate_id INT DEFAULT NULL;
    DECLARE v_duplicate_count INT DEFAULT 0;

    SET v_job_status = (
        SELECT jp.Status
        FROM JOB_POSTING AS jp
        WHERE jp.JobID = NEW.JobID
    );

    IF v_job_status IS NOT NULL AND v_job_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Job posting is not Active.';
    END IF;

    SET v_candidate_id = (
        SELECT r.CandidateID
        FROM RESUME AS r
        WHERE r.ResumeID = NEW.ResumeID
    );

    IF NEW.Status <> 'Withdrawn' AND v_candidate_id IS NOT NULL THEN
        SELECT COUNT(*)
        INTO v_duplicate_count
        FROM APPLICATION AS a
        INNER JOIN RESUME AS existing_resume
            ON existing_resume.ResumeID = a.ResumeID
        WHERE a.JobID = NEW.JobID
          AND existing_resume.CandidateID = v_candidate_id
          AND a.Status <> 'Withdrawn';
        IF v_duplicate_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[CONFLICT] Candidate already has an active application for this job.';
        END IF;
    END IF;
END$$

-- TRIGGER 2: BEFORE UPDATE ON APPLICATION
DROP TRIGGER IF EXISTS trg_2_2_1_application_before_update$$
CREATE TRIGGER trg_2_2_1_application_before_update
BEFORE UPDATE ON APPLICATION
FOR EACH ROW
BEGIN
    DECLARE v_job_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_old_candidate_id INT DEFAULT NULL;
    DECLARE v_new_candidate_id INT DEFAULT NULL;
    DECLARE v_duplicate_count INT DEFAULT 0;

    IF NEW.Status <> 'Withdrawn' AND (NEW.JobID <> OLD.JobID OR OLD.Status = 'Withdrawn') THEN
        SET v_job_status = (
            SELECT jp.Status
            FROM JOB_POSTING AS jp
            WHERE jp.JobID = NEW.JobID
        );

        IF v_job_status IS NOT NULL AND v_job_status <> 'Active' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[FORBIDDEN] Job posting is not Active.';
        END IF;
    END IF;

    SET v_old_candidate_id = (
        SELECT r.CandidateID
        FROM RESUME AS r
        WHERE r.ResumeID = OLD.ResumeID
    );

    SET v_new_candidate_id = (
        SELECT r.CandidateID
        FROM RESUME AS r
        WHERE r.ResumeID = NEW.ResumeID
    );

    IF v_old_candidate_id IS NOT NULL
       AND v_new_candidate_id IS NOT NULL
       AND v_old_candidate_id <> v_new_candidate_id THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Resume belongs to another candidate.';
    END IF;

    IF NEW.Status <> 'Withdrawn' AND v_new_candidate_id IS NOT NULL THEN
        SELECT COUNT(*)
        INTO v_duplicate_count
        FROM APPLICATION AS a
        INNER JOIN RESUME AS existing_resume
            ON existing_resume.ResumeID = a.ResumeID
        WHERE a.JobID = NEW.JobID
          AND existing_resume.CandidateID = v_new_candidate_id
          AND a.Status <> 'Withdrawn'
          AND a.ApplicationID <> OLD.ApplicationID;

        IF v_duplicate_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[CONFLICT] Candidate already has an active application for this job.';
        END IF;
    END IF;
END$$

-- Kiểm thử tự động Mục 2.2.1
DROP PROCEDURE IF EXISTS sp_Test_m2_nam$$
CREATE PROCEDURE sp_Test_m2_nam()
BEGIN
    DECLARE v_caught INT DEFAULT 0;
    DECLARE v_err_msg VARCHAR(255) DEFAULT NULL;
    DECLARE v_fail_count INT DEFAULT 0;

    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_err_msg = MESSAGE_TEXT;
        SET v_caught = 1;
    END;

    -- Test 1: Apply to a closed job
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    INSERT INTO APPLICATION (JobID, ResumeID, Status) VALUES (7, 1, 'Submitted');
    SELECT '2.2.1 Block apply to Closed job' AS TestCase,
           IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 0 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 2: Duplicated application
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    INSERT INTO APPLICATION (JobID, ResumeID, Status) VALUES (1, 2, 'Submitted');
    SELECT '2.2.1 Block duplicate active apply via 2nd CV' AS TestCase,
           IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 0 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 3: Update application on a closed job
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    UPDATE APPLICATION SET JobID = 7 WHERE ApplicationID = 1;
    SELECT '2.2.1 Block UPDATE to Closed job' AS TestCase,
           IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 0 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 4: Update CV to other candidate's CV
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    UPDATE APPLICATION SET ResumeID = 4 WHERE ApplicationID = 1;
    SELECT '2.2.1 Block changing CV owner' AS TestCase,
           IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 0 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 5: Reactivate a duplicated application
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    UPDATE APPLICATION
       SET JobID = 1, Status = 'Submitted'
     WHERE ApplicationID = 7;
    SELECT '2.2.1 Block reactivating duplicate application' AS TestCase,
           IF(v_caught = 1, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 0 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 6: Changing CV (on the same candidate)
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    UPDATE APPLICATION SET ResumeID = 2 WHERE ApplicationID = 1;
    SELECT '2.2.1 Allow another CV of same candidate' AS TestCase,
           IF(v_caught = 0, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 1 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 7: Withdraw application on a closed job
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    UPDATE JOB_POSTING SET Status = 'Closed' WHERE JobID = 1;
    IF v_caught = 0 THEN
        UPDATE APPLICATION SET Status = 'Withdrawn' WHERE ApplicationID = 1;
    END IF;
    SELECT '2.2.1 Allow withdrawal after job closes' AS TestCase,
           IF(v_caught = 0, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 1 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 8: Add an application to an active job
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    INSERT INTO APPLICATION (JobID, ResumeID, Status) VALUES (1, 4, 'Submitted');
    SELECT '2.2.1 Allow valid INSERT to Active job' AS TestCase,
           IF(v_caught = 0, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 1 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    -- Test 9: Advance existing application status after job closes
    START TRANSACTION;
    SET v_caught = 0; SET v_err_msg = NULL;
    UPDATE JOB_POSTING SET Status = 'Closed' WHERE JobID = 1;
    IF v_caught = 0 THEN
        UPDATE APPLICATION SET Status = 'Offered' WHERE ApplicationID = 1;
    END IF;
    SELECT '2.2.1 Allow advancing existing application after job closes' AS TestCase,
           IF(v_caught = 0, 'PASS', 'FAIL') AS Verdict,
           v_err_msg AS Message;
    IF v_caught = 1 THEN SET v_fail_count = v_fail_count + 1; END IF;
    ROLLBACK;

    SELECT '2.2.1 Overall result' AS TestCase,
           IF(v_fail_count = 0, 'PASS', 'FAIL') AS Verdict,
           CONCAT('Failed cases: ', v_fail_count) AS Message;
END$$

DELIMITER ;

CALL sp_Test_m2_nam();
DROP PROCEDURE IF EXISTS sp_Test_m2_nam;

