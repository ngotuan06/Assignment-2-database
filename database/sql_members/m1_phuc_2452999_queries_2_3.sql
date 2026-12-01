-- ============================================================================
-- MODULE ĐỘC LẬP 1 — NGUYỄN ĐÌNH PHÚC (MSSV: 2452999)
-- MỤC 2.3: 2 STORED PROCEDURES TRUY VẤN DỮ LIỆU (CHỈ CHỨA CÂU LỆNH SELECT)
-- Database: recruitment_db (20 bảng chuẩn theo Final.drawio — database/sql_base/01_schema_chot.sql)
-- Lệnh tự kiểm thử độc lập (chạy trong Codespace hoặc máy cá nhân):
--   bash scripts/run_member_sql.sh m1_phuc
-- ============================================================================

USE recruitment_db;

DELIMITER $$

-- ============================================================================
-- 2.3.1 sp_SearchJobPostings
-- Yêu cầu đề bài (task.docx Mục 2.3 & 3.2):
--   - Chỉ chứa câu lệnh SELECT, nối >= 2 bảng (khuyến nghị nối JOB_POSTING,
--     COMPANY, JOB_IN_CATEGORY, JOB_CATEGORY, JOB_SKILL, SKILL).
--   - Liên kết trực tiếp tới bảng JOB_POSTING của Mục 2.1.
--   - Có mệnh đề WHERE lọc theo tham số đầu vào (p_Keyword, p_CategoryID,
--     p_Location, p_JobLevel, p_EmploymentType, p_MinSalary, p_Status)
--     và mệnh đề ORDER BY (p_SortBy: 'newest', 'salary_desc', 'salary_asc', 'applicants_desc').
--   - Giữ nguyên chữ ký 8 tham số IN và tên 19 cột trả về bên dưới để ráp vào Màn hình 3.2.
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_SearchJobPostings$$
CREATE PROCEDURE sp_SearchJobPostings(
    IN p_Keyword        VARCHAR(150),
    IN p_CategoryID     INT,
    IN p_Location       VARCHAR(150),
    IN p_JobLevel       VARCHAR(50),
    IN p_EmploymentType VARCHAR(50),
    IN p_MinSalary      DECIMAL(15, 2),
    IN p_Status         VARCHAR(20),
    IN p_SortBy         VARCHAR(30)
)
BEGIN
    -- TODO (Phúc - 2452999): Hoàn thiện JOIN >= 2 bảng + WHERE theo 7 bộ lọc + GROUP BY + ORDER BY
    SELECT
        jp.JobID,
        jp.Title,
        jp.JobLevel,
        jp.SalaryMin,
        jp.SalaryMax,
        jp.IsNegotiable,
        jp.EmploymentType,
        jp.WorkingHours,
        jp.Work_Address,
        jp.Posted_Date,
        jp.Status,
        jp.Applicant_Count,
        jp.CompanyID,
        jp.EmployerID,
        c.Company_Name,
        c.LogoURL,
        c.VerifiedStatus AS CompanyVerifiedStatus,
        NULL AS Categories,
        NULL AS RequiredSkills
    FROM JOB_POSTING jp
    INNER JOIN COMPANY c ON jp.CompanyID = c.CompanyID
    WHERE 1 = 1
    ORDER BY jp.Posted_Date DESC, jp.JobID DESC;
END$$

-- ============================================================================
-- 2.3.2 sp_GetCompanyRecruitmentAnalytics
-- Yêu cầu đề bài (task.docx Mục 2.3 & 3.3):
--   - Chỉ chứa câu lệnh SELECT, nối >= 2 bảng (COMPANY, INDUSTRY, JOB_POSTING, APPLICATION).
--   - Bắt buộc có đủ: Aggregate functions (COUNT, SUM, AVG, MAX) + WHERE + GROUP BY + HAVING + ORDER BY.
--   - LƯU Ý CHỐNG NHÂN BẢN DÒNG (1:N join fan-out): Gom số đơn theo từng JobID bằng CTE
--     (WITH job_app_stats AS (...)) trước khi LEFT JOIN vào JOB_POSTING để AVG(jp.SalaryMax)
--     không bị tính sai khi 1 tin có nhiều đơn ứng tuyển!
--   - Giữ nguyên chữ ký 6 tham số IN và tên 11 cột trả về bên dưới để ráp vào Màn hình 3.3.
-- ============================================================================
DROP PROCEDURE IF EXISTS sp_GetCompanyRecruitmentAnalytics$$
CREATE PROCEDURE sp_GetCompanyRecruitmentAnalytics(
    IN p_IndustryID      INT,
    IN p_PostedFrom      DATE,
    IN p_PostedTo        DATE,
    IN p_MinJobs         INT,
    IN p_MinApplications INT,
    IN p_SortBy          VARCHAR(30)
)
BEGIN
    -- TODO (Phúc - 2452999): Hoàn thiện CTE + JOIN + Aggregate + WHERE + GROUP BY + HAVING + ORDER BY
    SELECT
        c.CompanyID,
        c.Company_Name,
        c.City,
        ind.IndustryName AS MainIndustry,
        c.Open_Positions,
        c.Follower_Count,
        COUNT(jp.JobID) AS TotalJobsInPeriod,
        0 AS TotalApplications,
        0 AS OfferedOrAcceptedCount,
        ROUND(COALESCE(AVG(jp.SalaryMax), 0), 2) AS AvgMaxSalary,
        COALESCE(MAX(jp.SalaryMax), 0) AS HighestMaxSalary
    FROM COMPANY c
    INNER JOIN INDUSTRY ind ON c.MainIndustryID = ind.IndustryID
    INNER JOIN JOB_POSTING jp ON c.CompanyID = jp.CompanyID
    GROUP BY c.CompanyID, c.Company_Name, c.City, ind.IndustryName, c.Open_Positions, c.Follower_Count
    HAVING COUNT(jp.JobID) >= COALESCE(p_MinJobs, 0)
    ORDER BY c.CompanyID ASC;
END$$

DELIMITER ;

-- ============================================================================
-- CÂU LỆNH CALL DEMO KHI THUYẾT TRÌNH MỤC 2.3
-- ============================================================================
CALL sp_SearchJobPostings('Python', NULL, NULL, NULL, NULL, NULL, 'Active', 'newest');
CALL sp_GetCompanyRecruitmentAnalytics(NULL, NULL, NULL, 1, 0, 'total_applications');
