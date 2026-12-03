-- ============================================================================
-- MODULE ĐỘC LẬP 1 — NGUYỄN ĐÌNH PHÚC (MSSV: 2452999)
-- MỤC 2.3: 2 STORED PROCEDURES TRUY VẤN DỮ LIỆU (CHỈ CHỨA CÂU LỆNH SELECT)
-- Database: recruitment_db (20 bảng chuẩn theo Final.drawio — sql_base/01_schema_chot.sql)
-- Lệnh tự kiểm thử độc lập (chạy trong thư mục chot_nhom2):
--   powershell -ExecutionPolicy Bypass -File .\run_member_sql.ps1 -Member m1_phuc
-- ============================================================================

USE recruitment_db;

DELIMITER $$

-- ============================================================================
-- 2.3.1 sp_SearchJobPostings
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
        GROUP_CONCAT(DISTINCT jc.CategoryName ORDER BY jc.CategoryName SEPARATOR ', ') AS Categories,
        GROUP_CONCAT(DISTINCT CONCAT(s.SkillName, ' (', js.RequiredLevel, ')') ORDER BY s.SkillName SEPARATOR ', ') AS RequiredSkills
    FROM JOB_POSTING jp
    INNER JOIN COMPANY c
        ON jp.CompanyID = c.CompanyID
    LEFT JOIN JOB_IN_CATEGORY jic
        ON jp.JobID = jic.JobID
    LEFT JOIN JOB_CATEGORY jc
        ON jic.CategoryID = jc.CategoryID
    LEFT JOIN JOB_SKILL js
        ON jp.JobID = js.JobID
    LEFT JOIN SKILL s
        ON js.SkillID = s.SkillID
    WHERE
        -- 1. Lọc theo từ khóa trên tiêu đề, tên công ty, mô tả và yêu cầu
        (
            p_Keyword IS NULL OR TRIM(p_Keyword) = ''
            OR jp.Title LIKE CONCAT('%', TRIM(p_Keyword), '%')
            OR c.Company_Name LIKE CONCAT('%', TRIM(p_Keyword), '%')
            OR jp.Description LIKE CONCAT('%', TRIM(p_Keyword), '%')
            OR COALESCE(jp.Requirement, '') LIKE CONCAT('%', TRIM(p_Keyword), '%')
        )
        -- 2. Lọc theo danh mục nghề nghiệp (bao gồm cả các danh mục con của p_CategoryID)
        AND (
            p_CategoryID IS NULL OR p_CategoryID <= 0
            OR EXISTS (
                SELECT 1
                FROM JOB_IN_CATEGORY jic_f
                INNER JOIN JOB_CATEGORY jc_f ON jic_f.CategoryID = jc_f.CategoryID
                WHERE jic_f.JobID = jp.JobID
                  AND (jc_f.CategoryID = p_CategoryID OR jc_f.ParentID = p_CategoryID)
            )
        )
        -- 3. Lọc theo địa điểm làm việc (địa chỉ tin đăng hoặc thành phố trụ sở công ty)
        AND (
            p_Location IS NULL OR TRIM(p_Location) = ''
            OR jp.Work_Address LIKE CONCAT('%', TRIM(p_Location), '%')
            OR COALESCE(c.City, '') LIKE CONCAT('%', TRIM(p_Location), '%')
        )
        -- 4. Lọc theo cấp bậc (JobLevel)
        AND (
            p_JobLevel IS NULL OR TRIM(p_JobLevel) = '' OR UPPER(TRIM(p_JobLevel)) = 'ALL'
            OR jp.JobLevel = TRIM(p_JobLevel)
        )
        -- 5. Lọc theo loại hình công việc (EmploymentType)
        AND (
            p_EmploymentType IS NULL OR TRIM(p_EmploymentType) = '' OR UPPER(TRIM(p_EmploymentType)) = 'ALL'
            OR jp.EmploymentType = TRIM(p_EmploymentType)
        )
        -- 6. Lọc theo mức lương tối thiểu (giữ lại tin lương thỏa thuận IsNegotiable = 1)
        AND (
            p_MinSalary IS NULL OR p_MinSalary <= 0
            OR jp.IsNegotiable = 1
            OR COALESCE(jp.SalaryMax, jp.SalaryMin, 0) >= p_MinSalary
        )
        -- 7. Lọc theo trạng thái tin (hỗ trợ 'ALL' hoặc NULL để xem tất cả)
        AND (
            p_Status IS NULL OR TRIM(p_Status) = '' OR UPPER(TRIM(p_Status)) = 'ALL'
            OR jp.Status = TRIM(p_Status)
        )
    GROUP BY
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
        c.VerifiedStatus
    ORDER BY
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'newest'))) = 'salary_desc' THEN jp.IsNegotiable END ASC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'newest'))) = 'salary_desc' THEN COALESCE(jp.SalaryMax, jp.SalaryMin, 0) END DESC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'newest'))) = 'salary_asc' THEN jp.IsNegotiable END ASC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'newest'))) = 'salary_asc' THEN COALESCE(jp.SalaryMin, jp.SalaryMax, 0) END ASC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'newest'))) = 'applicants_desc' THEN jp.Applicant_Count END DESC,
        jp.Posted_Date DESC,
        jp.JobID DESC;
END$$

-- ============================================================================
-- 2.3.2 sp_GetCompanyRecruitmentAnalytics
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
    WITH job_app_stats AS (
        SELECT
            app.JobID,
            COUNT(app.ApplicationID) AS ActiveAppCount,
            SUM(CASE WHEN app.Status IN ('Offered', 'Accepted') THEN 1 ELSE 0 END) AS OfferedAcceptedCount
        FROM APPLICATION app
        WHERE app.Status <> 'Withdrawn'
        GROUP BY app.JobID
    )
    SELECT
        c.CompanyID,
        c.Company_Name,
        c.City,
        ind.IndustryName AS MainIndustry,
        c.Open_Positions,
        c.Follower_Count,
        COUNT(jp.JobID) AS TotalJobsInPeriod,
        COALESCE(SUM(jas.ActiveAppCount), 0) AS TotalApplications,
        COALESCE(SUM(jas.OfferedAcceptedCount), 0) AS OfferedOrAcceptedCount,
        ROUND(COALESCE(AVG(jp.SalaryMax), 0), 2) AS AvgMaxSalary,
        COALESCE(MAX(jp.SalaryMax), 0) AS HighestMaxSalary
    FROM COMPANY c
    INNER JOIN INDUSTRY ind
        ON c.MainIndustryID = ind.IndustryID
    LEFT JOIN JOB_POSTING jp
        ON c.CompanyID = jp.CompanyID
        AND (p_PostedFrom IS NULL OR DATE(jp.Posted_Date) >= p_PostedFrom)
        AND (p_PostedTo   IS NULL OR DATE(jp.Posted_Date) <= p_PostedTo)
    LEFT JOIN job_app_stats jas
        ON jp.JobID = jas.JobID
    WHERE
        (
            p_IndustryID IS NULL OR p_IndustryID <= 0
            OR c.MainIndustryID = p_IndustryID
            OR ind.ParentID = p_IndustryID
        )
    GROUP BY
        c.CompanyID,
        c.Company_Name,
        c.City,
        ind.IndustryName,
        c.Open_Positions,
        c.Follower_Count
    HAVING
        COUNT(jp.JobID) >= COALESCE(p_MinJobs, 0)
        AND COALESCE(SUM(jas.ActiveAppCount), 0) >= COALESCE(p_MinApplications, 0)
    ORDER BY
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'total_applications'))) IN ('avg_salary', 'avg_salary_desc')
             THEN ROUND(COALESCE(AVG(jp.SalaryMax), 0), 2) END DESC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'total_applications'))) = 'open_positions'
             THEN c.Open_Positions END DESC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'total_applications'))) = 'followers'
             THEN c.Follower_Count END DESC,
        CASE WHEN LOWER(TRIM(COALESCE(p_SortBy, 'total_applications'))) IN ('total_jobs', 'total_jobs_desc')
             THEN COUNT(jp.JobID) END DESC,
        COALESCE(SUM(jas.ActiveAppCount), 0) DESC,
        c.CompanyID ASC;
END$$

DELIMITER ;

-- ============================================================================
-- CÂU LỆNH CALL DEMO KHI THUYẾT TRÌNH MỤC 2.3
-- ============================================================================
-- Demo 2.3.1: Tìm tin tuyển dụng có từ khóa 'Python', trạng thái 'Active', mới nhất
CALL sp_SearchJobPostings('Python', NULL, NULL, NULL, NULL, NULL, 'Active', 'newest');

-- Demo 2.3.1: Lọc toàn bộ tin đang mở tại TP. Hồ Chí Minh, sắp xếp lương giảm dần
CALL sp_SearchJobPostings(NULL, NULL, 'Hồ Chí Minh', NULL, NULL, 15000000, 'Active', 'salary_desc');

-- Demo 2.3.2: Thống kê tuyển dụng các công ty có >= 1 tin tuyển dụng, sắp xếp theo tổng đơn ứng tuyển
CALL sp_GetCompanyRecruitmentAnalytics(NULL, NULL, NULL, 1, 0, 'total_applications');

-- Demo 2.3.2: Thống kê ngành IT & Software (IndustryID = 1, gồm cả ngành con AI & Data = 4) theo mức lương trần trung bình
CALL sp_GetCompanyRecruitmentAnalytics(1, '2026-01-01', '2026-12-31', 1, 1, 'avg_salary');