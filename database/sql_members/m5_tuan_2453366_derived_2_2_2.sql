-- Mục 2.2.2: Trigger tính toán chuỗi thuộc tính dẫn xuất (B -> A)
-- Phụ trách: Thân Ngô Tuấn (2453366)
-- Chạy kiểm tra: bash scripts/run_member_sql.sh m5_tuan
-- Chuỗi phụ thuộc: COMPANY.Open_Positions (B) tính trước -> INDUSTRY.JobCount (A) tính từ B.
-- Thao tác DML ảnh hưởng: INSERT/UPDATE/DELETE trên JOB_POSTING; INSERT/UPDATE MainIndustryID/DELETE trên COMPANY.

USE recruitment_db;

DELIMITER $$

-- 1. Các Procedure bổ trợ tính theo thứ tự B trước -> A sau

-- Hàm cập nhật B (COMPANY.Open_Positions) cho 1 Công ty
DROP PROCEDURE IF EXISTS sp_update_company_open_positions$$
CREATE PROCEDURE sp_update_company_open_positions(IN target_company_id INT)
BEGIN
    IF target_company_id IS NOT NULL THEN
        UPDATE COMPANY
        SET Open_Positions = (
            SELECT COUNT(*) 
            FROM JOB_POSTING 
            WHERE CompanyID = target_company_id AND Status = 'Active'
        )
        WHERE CompanyID = target_company_id;
    END IF;
END$$

-- Hàm cập nhật A (INDUSTRY.JobCount) cho 1 Ngành nghề dựa vào B (COMPANY.Open_Positions)
DROP PROCEDURE IF EXISTS sp_update_industry_job_count$$
CREATE PROCEDURE sp_update_industry_job_count(IN target_industry_id INT)
BEGIN
    IF target_industry_id IS NOT NULL THEN
        UPDATE INDUSTRY
        SET JobCount = (
            SELECT COALESCE(SUM(Open_Positions), 0)
            FROM COMPANY
            WHERE MainIndustryID = target_industry_id
        )
        WHERE IndustryID = target_industry_id;
    END IF;
END$$

-- Hàm cập nhật chuỗi B -> A trọn gói cho 1 Công ty
DROP PROCEDURE IF EXISTS sp_recalculate_chain_by_company$$
CREATE PROCEDURE sp_recalculate_chain_by_company(IN target_company_id INT)
BEGIN
    DECLARE v_industry_id INT;
    IF target_company_id IS NOT NULL THEN
        -- BƯỚC 1: Tính B (Open_Positions) trước
        CALL sp_update_company_open_positions(target_company_id);
        
        -- Lấy MainIndustryID tương ứng từ COMPANY
        SELECT MainIndustryID INTO v_industry_id 
        FROM COMPANY 
        WHERE CompanyID = target_company_id;
        
        -- BƯỚC 2: Tính A (JobCount) từ B
        CALL sp_update_industry_job_count(v_industry_id);
    END IF;
END$$


-- 2. Các Trigger trên JOB_POSTING và COMPANY (tiền tố trg_2_2_2_)

-- Trigger 1: AFTER INSERT ON JOB_POSTING
DROP TRIGGER IF EXISTS trg_2_2_2_job_after_insert$$
CREATE TRIGGER trg_2_2_2_job_after_insert
AFTER INSERT ON JOB_POSTING
FOR EACH ROW
BEGIN
    CALL sp_recalculate_chain_by_company(NEW.CompanyID);
END$$

-- Trigger 2: AFTER UPDATE ON JOB_POSTING
DROP TRIGGER IF EXISTS trg_2_2_2_job_after_update$$
CREATE TRIGGER trg_2_2_2_job_after_update
AFTER UPDATE ON JOB_POSTING
FOR EACH ROW
BEGIN
    CALL sp_recalculate_chain_by_company(OLD.CompanyID);
    
    IF NEW.CompanyID <> OLD.CompanyID THEN
        CALL sp_recalculate_chain_by_company(NEW.CompanyID);
    END IF;
END$$

-- Trigger 3: AFTER DELETE ON JOB_POSTING
DROP TRIGGER IF EXISTS trg_2_2_2_job_after_delete$$
CREATE TRIGGER trg_2_2_2_job_after_delete
AFTER DELETE ON JOB_POSTING
FOR EACH ROW
BEGIN
    CALL sp_recalculate_chain_by_company(OLD.CompanyID);
END$$

-- Trigger 4: BEFORE INSERT ON COMPANY (Đảm bảo Open_Positions ban đầu = 0)
DROP TRIGGER IF EXISTS trg_2_2_2_company_before_insert$$
CREATE TRIGGER trg_2_2_2_company_before_insert
BEFORE INSERT ON COMPANY
FOR EACH ROW
BEGIN
    SET NEW.Open_Positions = 0;
END$$

-- Trigger 5: AFTER UPDATE ON COMPANY (Khi công ty đổi ngành nghề chính MainIndustryID)
DROP TRIGGER IF EXISTS trg_2_2_2_company_after_update$$
CREATE TRIGGER trg_2_2_2_company_after_update
AFTER UPDATE ON COMPANY
FOR EACH ROW
BEGIN
    IF NEW.MainIndustryID <=> OLD.MainIndustryID IS FALSE THEN
        CALL sp_update_industry_job_count(OLD.MainIndustryID);
        CALL sp_update_industry_job_count(NEW.MainIndustryID);
    END IF;
END$$

-- Trigger 6: AFTER DELETE ON COMPANY (Cập nhật lại JobCount của ngành khi xóa công ty)
DROP TRIGGER IF EXISTS trg_2_2_2_company_after_delete$$
CREATE TRIGGER trg_2_2_2_company_after_delete
AFTER DELETE ON COMPANY
FOR EACH ROW
BEGIN
    CALL sp_update_industry_job_count(OLD.MainIndustryID);
END$$


-- 3. Kiểm thử tự động Mục 2.2.2 trên dữ liệu mẫu
DROP PROCEDURE IF EXISTS sp_Test_m5_tuan$$
CREATE PROCEDURE sp_Test_m5_tuan()
BEGIN
    -- Chỉ định chính xác CompanyID = 1 (FPT), EmployerID = 7 (Lan Hoàng), IndustryID = 1 (IT_SW)
    DECLARE v_comp_id INT DEFAULT 1;
    DECLARE v_employer_id INT DEFAULT 7;
    DECLARE v_ind_id INT DEFAULT 1;

    DECLARE v_b_before INT DEFAULT 0;
    DECLARE v_a_before INT DEFAULT 0;
    DECLARE v_b_after INT DEFAULT 0;
    DECLARE v_a_after INT DEFAULT 0;
    DECLARE v_ind2_before INT DEFAULT 0;
    DECLARE v_ind2_after INT DEFAULT 0;
    DECLARE v_test_job_id INT DEFAULT NULL;

    -- BƯỚC 0: Đồng bộ lại số liệu chuẩn từ Seed Data
    CALL sp_recalculate_chain_by_company(v_comp_id);

    -- Lưu trạng thái ban đầu (Kỳ vọng B = 2, A = 3)
    SELECT Open_Positions INTO v_b_before FROM COMPANY WHERE CompanyID = v_comp_id;
    SELECT JobCount INTO v_a_before FROM INDUSTRY WHERE IndustryID = v_ind_id;

    -- 1. TEST INSERT: Tạo tin 'Active' mới hợp lệ hoàn toàn với FK_JOB_Employer_Company (Emp 7 thuộc Comp 1)
    INSERT INTO JOB_POSTING (
        CompanyID, EmployerID, Title, JobLevel, SalaryMin, SalaryMax, 
        Work_Address, IsNegotiable, EmploymentType, WorkingHours, Posted_Date, Status, Description, Requirement
    )
    VALUES (
        v_comp_id, v_employer_id, '[TEST M5] Senior Developer', 'Senior', 10000000.00, 20000000.00, 
        'TP.HCM', 0, 'Full-time', '40h/week', NOW(), 'Active', 'Mô tả test', 'Yêu cầu test'
    );
    
    SET v_test_job_id = LAST_INSERT_ID();

    -- Lưu trạng thái sau khi Insert
    SELECT Open_Positions INTO v_b_after FROM COMPANY WHERE CompanyID = v_comp_id;
    SELECT JobCount INTO v_a_after FROM INDUSTRY WHERE IndustryID = v_ind_id;

    -- In bảng kiểm thử INSERT
    SELECT 
        'TEST INSERT' AS Test_Case,
        v_b_before AS B_OpenPos_Before,
        v_b_after AS B_OpenPos_After,
        v_a_before AS A_JobCount_Before,
        v_a_after AS A_JobCount_After,
        IF(v_b_after = v_b_before + 1 AND v_a_after = v_a_before + 1, 'PASS', 'FAIL') AS Verdict;

    -- 1b. TEST UPDATE: Đổi Status 'Active' -> 'Closed' -> B & A phải giảm về giá trị ban đầu
    UPDATE JOB_POSTING SET Status = 'Closed' WHERE JobID = v_test_job_id;
    SELECT Open_Positions INTO v_b_after FROM COMPANY WHERE CompanyID = v_comp_id;
    SELECT JobCount INTO v_a_after FROM INDUSTRY WHERE IndustryID = v_ind_id;

    SELECT
        'TEST UPDATE (Active -> Closed)' AS Test_Case,
        v_b_before AS B_OpenPos_Expected,
        v_b_after AS B_OpenPos_After,
        v_a_before AS A_JobCount_Expected,
        v_a_after AS A_JobCount_After,
        IF(v_b_after = v_b_before AND v_a_after = v_a_before, 'PASS', 'FAIL') AS Verdict;

    -- 2. DỌN DẸP DỮ LIỆU TEST (DELETE tin vừa tạo)
    IF v_test_job_id IS NOT NULL THEN
        DELETE FROM JOB_POSTING WHERE JobID = v_test_job_id;
    END IF;

    -- 3. TEST UPDATE COMPANY.MainIndustryID (1 -> 2 -> 1)
    SELECT JobCount INTO v_ind2_before FROM INDUSTRY WHERE IndustryID = 2;
    UPDATE COMPANY SET MainIndustryID = 2 WHERE CompanyID = v_comp_id;
    SELECT JobCount INTO v_a_after FROM INDUSTRY WHERE IndustryID = v_ind_id;
    SELECT JobCount INTO v_ind2_after FROM INDUSTRY WHERE IndustryID = 2;

    SELECT
        'TEST UPDATE COMPANY MainIndustryID (1 -> 2)' AS Test_Case,
        v_a_before - v_b_before AS Ind1_Expected,
        v_a_after AS Ind1_After,
        v_ind2_before + v_b_before AS Ind2_Expected,
        v_ind2_after AS Ind2_After,
        IF(v_a_after = v_a_before - v_b_before AND v_ind2_after = v_ind2_before + v_b_before, 'PASS', 'FAIL') AS Verdict;

    UPDATE COMPANY SET MainIndustryID = v_ind_id WHERE CompanyID = v_comp_id;

    -- Lưu trạng thái sau khi Cleanup
    SELECT Open_Positions INTO v_b_after FROM COMPANY WHERE CompanyID = v_comp_id;
    SELECT JobCount INTO v_a_after FROM INDUSTRY WHERE IndustryID = v_ind_id;

    -- In bảng kiểm thử CLEANUP
    SELECT 
        'CLEANUP & RESTORE' AS Test_Case,
        v_b_after AS B_OpenPos_Restored,
        v_a_after AS A_JobCount_Restored,
        IF(v_b_after = v_b_before AND v_a_after = v_a_before, 'PASS', 'FAIL') AS Verdict;

    -- In dòng kết luận
    IF v_b_after = v_b_before AND v_a_after = v_a_before THEN
        SELECT '[OK] Completed target m5_tuan cleanly on recruitment_db.' AS Status;
    ELSE
        SELECT '[FAIL] Error occurred during m5_tuan test.' AS Status;
    END IF;
END$$

DELIMITER ;

CALL sp_Test_m5_tuan();
DROP PROCEDURE IF EXISTS sp_Test_m5_tuan;
