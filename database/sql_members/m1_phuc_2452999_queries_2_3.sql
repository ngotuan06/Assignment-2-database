-- Mục 2.3: 2 Stored Procedures truy vấn SELECT
-- Phụ trách: Nguyễn Đình Phúc (2452999)

USE recruitment_db;

DELIMITER $$

-- 2.3.1 Tìm kiếm và sắp xếp tin tuyển dụng (nối >= 2 bảng, có WHERE + ORDER BY)
-- Giữ nguyên tham số vào và tên các cột SELECT bên dưới để khớp với Màn hình 3.2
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
    -- TODO: Viết câu truy vấn nối bảng JOB_POSTING, COMPANY, JOB_IN_CATEGORY, JOB_CATEGORY...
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

-- 2.3.2 Thống kê tuyển dụng theo công ty (Aggregate + WHERE + GROUP BY + HAVING + ORDER BY)
-- Giữ nguyên tham số vào và tên các cột SELECT bên dưới để khớp với Màn hình 3.3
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
    -- TODO: Hoàn thiện gom nhóm theo JobID trước khi tính AVG(SalaryMax) + lọc WHERE / HAVING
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

CALL sp_SearchJobPostings('Python', NULL, NULL, NULL, NULL, NULL, 'Active', 'newest');
CALL sp_GetCompanyRecruitmentAnalytics(NULL, NULL, NULL, 1, 0, 'total_applications');
