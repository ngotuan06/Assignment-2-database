-- Mục 2.2.2: Trigger tính thuộc tính dẫn xuất theo chuỗi phụ thuộc B -> A
-- Phụ trách: Thân Ngô Tuấn (2453366)
-- Khi INSERT / UPDATE / DELETE trên JOB_POSTING:
--   Bước 1 (B): Cập nhật COMPANY.Open_Positions (đếm tin Status = 'Active' của công ty).
--   Bước 2 (A): Cập nhật INDUSTRY.JobCount = tổng Open_Positions của các công ty thuộc MainIndustryID.

USE recruitment_db;

DELIMITER $$

-- TODO: Viết các trigger trg_2_2_2_job_after_insert / update / delete (và khi đổi MainIndustryID trên COMPANY)

DROP PROCEDURE IF EXISTS sp_Test_m5_tuan$$
CREATE PROCEDURE sp_Test_m5_tuan()
BEGIN
    -- TODO: Thêm kịch bản test tăng/giảm Open_Positions và JobCount rồi xóa dữ liệu tạm
    SELECT 'm5_tuan loaded' AS Status;
END$$

DELIMITER ;

CALL sp_Test_m5_tuan();
