-- ASSIGNMENT 2 - DATABASE SYSTEMS (CO2013 - HCMUT) - CLASS CC03 - GROUP 2
-- HỆ THỐNG TUYỂN DỤNG TRỰC TUYẾN (ONLINE RECRUITMENT PLATFORM)
-- DBMS: MySQL 8.0+
-- FILE: database/sql_base/01_schema_chot.sql
-- ÁNH XẠ CHÍNH XÁC 1-1 TỪ SƠ ĐỒ EERD ĐÃ SỬA: docs/Final.drawio (Tab 1: EERD Phan 4)
-- QUY MÔ CHỐT: ĐÚNG 20 BẢNG (0 bảng thừa, 0 chức năng đã bỏ)

DROP DATABASE IF EXISTS recruitment_db;
CREATE DATABASE recruitment_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE recruitment_db;

-- NHÓM 1: DANH MỤC NỀN TẢNG (3 BẢNG: INDUSTRY, JOB_CATEGORY, SKILL)

-- 1. INDUSTRY (Lĩnh vực ngành nghề + Quan hệ đệ quy 1:N PARENT_OF)
CREATE TABLE INDUSTRY (
    IndustryID      INT             NOT NULL AUTO_INCREMENT,
    IndustryCode    VARCHAR(20)     NOT NULL,
    IndustryName    VARCHAR(100)    NOT NULL,
    Level           INT             NOT NULL DEFAULT 1,
    JobCount        INT             NOT NULL DEFAULT 0, -- Derived attribute (nét đứt trên EERD)
    ParentID        INT             NULL,               -- FK đệ quy PARENT_OF (1 parent : N child)
    CONSTRAINT PK_INDUSTRY          PRIMARY KEY (IndustryID),
    CONSTRAINT UQ_INDUSTRY_Code     UNIQUE (IndustryCode),
    CONSTRAINT UQ_INDUSTRY_Name     UNIQUE (IndustryName),
    CONSTRAINT FK_IND_Parent        FOREIGN KEY (ParentID)
        REFERENCES INDUSTRY(IndustryID)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT CK_IND_Level         CHECK (Level >= 1),
    CONSTRAINT CK_IND_JobCount      CHECK (JobCount >= 0)
) ENGINE=InnoDB;

-- 2. JOB_CATEGORY (Danh mục nghề nghiệp + Quan hệ đệ quy 1:N PARENT_OF)
CREATE TABLE JOB_CATEGORY (
    CategoryID      INT             NOT NULL AUTO_INCREMENT,
    CategoryName    VARCHAR(100)    NOT NULL,
    Level           INT             NOT NULL DEFAULT 1, -- Derived attribute (nét đứt trên EERD)
    ParentID        INT             NULL,               -- FK đệ quy PARENT_OF (1 parent : N child)
    CONSTRAINT PK_JOB_CATEGORY      PRIMARY KEY (CategoryID),
    CONSTRAINT UQ_CAT_Name          UNIQUE (CategoryName),
    CONSTRAINT FK_CAT_Parent        FOREIGN KEY (ParentID)
        REFERENCES JOB_CATEGORY(CategoryID)
        ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT CK_CAT_Level         CHECK (Level >= 1)
) ENGINE=InnoDB;

-- 3. SKILL (Kỹ năng chuyên môn)
CREATE TABLE SKILL (
    SkillID         INT             NOT NULL AUTO_INCREMENT,
    SkillName       VARCHAR(100)    NOT NULL,
    CONSTRAINT PK_SKILL             PRIMARY KEY (SkillID),
    CONSTRAINT UQ_SKILL_Name        UNIQUE (SkillName)
) ENGINE=InnoDB;

-- NHÓM 2: TÀI KHOẢN & ỨNG VIÊN (3 BẢNG: USER, USER_PHONE, CANDIDATE)

-- 4. USER (Thực thể cha - Tổng quát hóa toàn phần rời nhau '= d' sang CANDIDATE & EMPLOYER)
CREATE TABLE `USER` (
    UserID          INT             NOT NULL AUTO_INCREMENT,
    Email           VARCHAR(255)    NOT NULL,
    Password        VARCHAR(255)    NOT NULL,
    First_Name      VARCHAR(100)    NOT NULL,           -- Thuộc tính phức hợp Full_Name
    Last_Name       VARCHAR(100)    NOT NULL,           -- Thuộc tính phức hợp Full_Name
    Gender          ENUM('Male','Female','Other') NULL,
    Account_Status  ENUM('Active','Inactive','Banned','Pending') NOT NULL DEFAULT 'Active',
    TwoFA_Status    TINYINT(1)      NOT NULL DEFAULT 0, -- Ánh xạ 2FA_status trên EERD
    Created_At      DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_USER              PRIMARY KEY (UserID),
    CONSTRAINT UQ_USER_Email        UNIQUE (Email),
    CONSTRAINT CK_USER_Email        CHECK (Email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$'),
    CONSTRAINT CK_USER_Password     CHECK (CHAR_LENGTH(Password) >= 8),
    CONSTRAINT CK_USER_TwoFA        CHECK (TwoFA_Status IN (0, 1))
) ENGINE=InnoDB;

-- 5. USER_PHONE (Thuộc tính đa trị Phone_Numbers của USER)
CREATE TABLE USER_PHONE (
    UserID          INT             NOT NULL,
    Phone_Number    VARCHAR(20)     NOT NULL,
    CONSTRAINT PK_USER_PHONE        PRIMARY KEY (UserID, Phone_Number),
    CONSTRAINT FK_PHONE_User        FOREIGN KEY (UserID)
        REFERENCES `USER`(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_PHONE_Format      CHECK (Phone_Number REGEXP '^[0-9]{9,15}$')
) ENGINE=InnoDB;

-- 6. CANDIDATE (Thực thể con Subclass của USER)
CREATE TABLE CANDIDATE (
    UserID                  INT             NOT NULL,
    Years_Of_Experience     DECIMAL(4,1)    NOT NULL DEFAULT 0.0,
    Is_Verified             TINYINT(1)      NOT NULL DEFAULT 0,
    Job_Search_Status       ENUM('Actively Looking','Open to Opportunities','Not Looking')
                                            NOT NULL DEFAULT 'Open to Opportunities',
    Allow_Job_Suggestion    TINYINT(1)      NOT NULL DEFAULT 1,
    Wage_Min                DECIMAL(15,2)   NULL,
    Wage_Max                DECIMAL(15,2)   NULL,
    Expected_Position       VARCHAR(200)    NULL,
    Target_Industry         VARCHAR(200)    NULL,
    CONSTRAINT PK_CANDIDATE         PRIMARY KEY (UserID),
    CONSTRAINT FK_CAND_User         FOREIGN KEY (UserID)
        REFERENCES `USER`(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_CAND_Exp          CHECK (Years_Of_Experience >= 0),
    CONSTRAINT CK_CAND_Verified     CHECK (Is_Verified IN (0, 1)),
    CONSTRAINT CK_CAND_Suggestion   CHECK (Allow_Job_Suggestion IN (0, 1)),
    CONSTRAINT CK_CAND_Wage         CHECK (
        (Wage_Min IS NULL OR Wage_Min >= 0)
        AND (Wage_Max IS NULL OR Wage_Max >= 0)
        AND (Wage_Min IS NULL OR Wage_Max IS NULL OR Wage_Min <= Wage_Max)
    )
) ENGINE=InnoDB;

-- NHÓM 3: DOANH NGHIỆP & NHÀ TUYỂN DỤNG (3 BẢNG: COMPANY, BRAND_PAGE, EMPLOYER)

-- 7. COMPANY (Doanh nghiệp + Quan hệ HAS_MAIN_INDUSTRY N:1 tham gia toàn phần '=' với INDUSTRY)
CREATE TABLE COMPANY (
    CompanyID           INT             NOT NULL AUTO_INCREMENT,
    Company_Name        VARCHAR(255)    NOT NULL,
    Founded_Year        YEAR            NULL,
    CompanySize         ENUM('1-10','11-50','51-200','201-500','501-1000','1001-5000','5001+') NULL,
    Website             VARCHAR(500)    NULL,
    Description         TEXT            NULL,
    LogoURL             VARCHAR(1000)   NULL,
    VerifiedStatus      ENUM('Pending','Verified','Rejected') NOT NULL DEFAULT 'Pending',
    Follower_Count      INT             NOT NULL DEFAULT 0, -- Derived attribute (nét đứt trên EERD)
    Open_Positions      INT             NOT NULL DEFAULT 0, -- Derived attribute (nét đứt trên EERD)
    -- Thuộc tính phức hợp Address (Street, Ward, City)
    Street              VARCHAR(300)    NULL,
    Ward                VARCHAR(100)    NULL,
    City                VARCHAR(100)    NULL,
    MainIndustryID      INT             NOT NULL,           -- Tham gia toàn phần (=) vào HAS_MAIN_INDUSTRY
    CONSTRAINT PK_COMPANY           PRIMARY KEY (CompanyID),
    CONSTRAINT FK_COMP_MainInd      FOREIGN KEY (MainIndustryID)
        REFERENCES INDUSTRY(IndustryID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT CK_COMP_Followers    CHECK (Follower_Count >= 0),
    CONSTRAINT CK_COMP_OpenPos      CHECK (Open_Positions >= 0)
) ENGINE=InnoDB;

-- 8. BRAND_PAGE (Trang thương hiệu + Quan hệ 1:1 HAS_BRAND_PAGE với COMPANY)
CREATE TABLE BRAND_PAGE (
    PageID          INT             NOT NULL AUTO_INCREMENT,
    CompanyID       INT             NOT NULL,
    BannerURL       VARCHAR(1000)   NULL,
    IntroVideoURL   VARCHAR(1000)   NULL,
    CONSTRAINT PK_BRAND_PAGE        PRIMARY KEY (PageID),
    CONSTRAINT UQ_BP_Company        UNIQUE (CompanyID),
    CONSTRAINT FK_BP_Company        FOREIGN KEY (CompanyID)
        REFERENCES COMPANY(CompanyID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 9. EMPLOYER (Thực thể con Subclass của USER + Quan hệ WORK_FOR N:1 toàn phần '=' với COMPANY)
CREATE TABLE EMPLOYER (
    UserID                      INT             NOT NULL,
    CompanyID                   INT             NOT NULL,
    Work_Position               VARCHAR(200)    NULL,
    Social_Account              VARCHAR(255)    NULL,       -- Ánh xạ Social Account trên EERD
    Business_License_Status     ENUM('Pending','Verified','Rejected') NOT NULL DEFAULT 'Pending',
    CONSTRAINT PK_EMPLOYER          PRIMARY KEY (UserID),
    CONSTRAINT UQ_EMP_User_Company  UNIQUE (UserID, CompanyID), -- Hỗ trợ Composite FK cho JOB_POSTING ngay ở tầng DDL
    CONSTRAINT FK_EMP_User          FOREIGN KEY (UserID)
        REFERENCES `USER`(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_EMP_Company       FOREIGN KEY (CompanyID)
        REFERENCES COMPANY(CompanyID)
        ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- NHÓM 4: HỒ SƠ CV & THỰC THỂ YẾU (3 BẢNG: RESUME, WORK_EXPERIENCE, EDUCATION)

-- 10. RESUME (Hồ sơ CV + Quan hệ OWN N:1 toàn phần '=' với CANDIDATE)
CREATE TABLE RESUME (
    ResumeID                INT             NOT NULL AUTO_INCREMENT,
    CandidateID             INT             NOT NULL,
    Title                   VARCHAR(255)    NOT NULL,
    Summary                 TEXT            NULL,
    Certifications          TEXT            NULL,           -- Thuộc tính đơn trên EERD mới (thay bảng yếu cũ)
    File_Url                VARCHAR(1000)   NULL,
    Resume_Type             ENUM('File','Profile') NOT NULL DEFAULT 'Profile',
    Is_Public               TINYINT(1)      NOT NULL DEFAULT 1,
    Is_Default              TINYINT(1)      NOT NULL DEFAULT 0,
    Total_Years_Experience  DECIMAL(4,1)    NOT NULL DEFAULT 0.0, -- Derived attribute (nét đứt trên EERD)
    CONSTRAINT PK_RESUME            PRIMARY KEY (ResumeID),
    CONSTRAINT FK_RES_Candidate     FOREIGN KEY (CandidateID)
        REFERENCES CANDIDATE(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_RES_Exp           CHECK (Total_Years_Experience >= 0),
    CONSTRAINT CK_RES_Flags         CHECK (Is_Public IN (0, 1) AND Is_Default IN (0, 1)),
    CONSTRAINT CK_RES_FileUrl       CHECK (
        Resume_Type <> 'File' OR (File_Url IS NOT NULL AND TRIM(File_Url) <> '')
    )
) ENGINE=InnoDB;

-- Đảm bảo mỗi ứng viên có tối đa 1 CV đặt làm mặc định (Is_Default = 1) ngay ở tầng DDL
CREATE UNIQUE INDEX UQ_RES_Default_Per_Candidate
    ON RESUME ((CASE WHEN Is_Default = 1 THEN CandidateID ELSE NULL END));

-- 11. WORK_EXPERIENCE (Thực thể yếu Work_Experience phụ thuộc RESUME qua Has_WorkExpr)
CREATE TABLE WORK_EXPERIENCE (
    ResumeID        INT             NOT NULL,
    Exp_Order       INT             NOT NULL,           -- Partial key
    Company_Name    VARCHAR(255)    NOT NULL,
    Position        VARCHAR(200)    NOT NULL,
    Start_Date      DATE            NOT NULL,
    End_Date        DATE            NULL,
    Description     TEXT            NULL,
    CONSTRAINT PK_WORK_EXP          PRIMARY KEY (ResumeID, Exp_Order),
    CONSTRAINT FK_WEXP_Resume       FOREIGN KEY (ResumeID)
        REFERENCES RESUME(ResumeID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_WEXP_Order        CHECK (Exp_Order >= 1),
    CONSTRAINT CK_WEXP_Date         CHECK (End_Date IS NULL OR End_Date >= Start_Date)
) ENGINE=InnoDB;

-- 12. EDUCATION (Thực thể yếu Education phụ thuộc RESUME qua Has_Edu)
CREATE TABLE EDUCATION (
    ResumeID        INT             NOT NULL,
    Edu_Order       INT             NOT NULL,           -- Partial key
    School_Name     VARCHAR(255)    NOT NULL,
    Major           VARCHAR(200)    NULL,
    Start_Date      DATE            NOT NULL,
    End_Date        DATE            NULL,
    CONSTRAINT PK_EDUCATION         PRIMARY KEY (ResumeID, Edu_Order),
    CONSTRAINT FK_EDU_Resume        FOREIGN KEY (ResumeID)
        REFERENCES RESUME(ResumeID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_EDU_Order         CHECK (Edu_Order >= 1),
    CONSTRAINT CK_EDU_Date          CHECK (End_Date IS NULL OR End_Date >= Start_Date)
) ENGINE=InnoDB;

-- NHÓM 5: TIN TUYỂN DỤNG & KỸ NĂNG / DANH MỤC (3 BẢNG: JOB_POSTING, JOB_IN_CATEGORY, JOB_SKILL)

-- 13. JOB_POSTING (Bảng trung tâm Mục 2.1 - Khớp chính xác 14 thuộc tính trên EERD mới)
CREATE TABLE JOB_POSTING (
    JobID               INT             NOT NULL AUTO_INCREMENT,
    CompanyID           INT             NOT NULL,       -- Quan hệ POSTS (1:N toàn phần '=')
    EmployerID          INT             NOT NULL,       -- Quan hệ POSTED_BY (1:N toàn phần '=')
    Title               VARCHAR(300)    NOT NULL,
    JobLevel            ENUM('Intern','Fresher','Junior','Mid-level','Senior','Leader','Manager','Director')
                                        NOT NULL DEFAULT 'Junior',
    SalaryMin           DECIMAL(15,2)   NULL,
    SalaryMax           DECIMAL(15,2)   NULL,
    Work_Address        VARCHAR(500)    NOT NULL,       -- Thuộc tính đơn Work_Address trên EERD mới
    IsNegotiable        TINYINT(1)      NOT NULL DEFAULT 0,
    EmploymentType      ENUM('Full-time','Part-time','Contract','Internship','Freelance')
                                        NOT NULL DEFAULT 'Full-time',
    WorkingHours        VARCHAR(100)    NULL,
    Posted_Date         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status              ENUM('Draft','Active','Paused','Closed','Expired')
                                        NOT NULL DEFAULT 'Active',
    Description         TEXT            NOT NULL,
    Requirement         TEXT            NULL,
    Applicant_Count     INT             NOT NULL DEFAULT 0, -- Derived attribute (nét đứt trên EERD)
    CONSTRAINT PK_JOB_POSTING           PRIMARY KEY (JobID),
    CONSTRAINT FK_JOB_Company           FOREIGN KEY (CompanyID)
        REFERENCES COMPANY(CompanyID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT FK_JOB_Employer          FOREIGN KEY (EmployerID)
        REFERENCES EMPLOYER(UserID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    -- Ràng buộc ngữ nghĩa ngay trong CREATE TABLE (task.docx 1.1): Employer chỉ đăng tin cho đúng công ty mình làm việc
    CONSTRAINT FK_JOB_Employer_Company  FOREIGN KEY (EmployerID, CompanyID)
        REFERENCES EMPLOYER(UserID, CompanyID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT CK_JOB_Negotiable        CHECK (IsNegotiable IN (0, 1)),
    CONSTRAINT CK_JOB_Salary            CHECK (
        (IsNegotiable = 0 AND SalaryMin IS NOT NULL AND SalaryMax IS NOT NULL AND SalaryMin > 0 AND SalaryMin <= SalaryMax)
        OR
        (IsNegotiable = 1 AND (SalaryMin IS NULL OR SalaryMin >= 0) AND (SalaryMax IS NULL OR SalaryMax >= 0)
         AND (SalaryMin IS NULL OR SalaryMax IS NULL OR SalaryMin <= SalaryMax))
    ),
    CONSTRAINT CK_JOB_ApplicantCount    CHECK (Applicant_Count >= 0)
) ENGINE=InnoDB;

-- 14. JOB_IN_CATEGORY (Quan hệ M:N BELONGS_TO giữa JOB_POSTING và JOB_CATEGORY)
CREATE TABLE JOB_IN_CATEGORY (
    JobID           INT             NOT NULL,
    CategoryID      INT             NOT NULL,
    CONSTRAINT PK_JOB_IN_CATEGORY   PRIMARY KEY (JobID, CategoryID),
    CONSTRAINT FK_JIC_Job           FOREIGN KEY (JobID)
        REFERENCES JOB_POSTING(JobID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_JIC_Category      FOREIGN KEY (CategoryID)
        REFERENCES JOB_CATEGORY(CategoryID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 15. JOB_SKILL (Quan hệ M:N REQUIRES giữa JOB_POSTING và SKILL kèm thuộc tính RequiredLevel)
CREATE TABLE JOB_SKILL (
    JobID           INT             NOT NULL,
    SkillID         INT             NOT NULL,
    RequiredLevel   ENUM('Beginner','Intermediate','Advanced','Expert')
                                    NOT NULL DEFAULT 'Intermediate',
    CONSTRAINT PK_JOB_SKILL         PRIMARY KEY (JobID, SkillID),
    CONSTRAINT FK_JS_Job            FOREIGN KEY (JobID)
        REFERENCES JOB_POSTING(JobID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_JS_Skill          FOREIGN KEY (SkillID)
        REFERENCES SKILL(SkillID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- NHÓM 6: ỨNG TUYỂN & PHỎNG VẤN (2 BẢNG: APPLICATION, INTERVIEW_SCHEDULE)

-- 16. APPLICATION (Đơn ứng tuyển: kết nối JOB_POSTING qua RECEIVE 1:N và RESUME qua USE 1:N)
-- Chuẩn 3NF theo đúng Final.drawio: KHÔNG dư cột CandidateID (suy ra qua RESUME.CandidateID)
CREATE TABLE APPLICATION (
    ApplicationID       INT             NOT NULL AUTO_INCREMENT,
    JobID               INT             NOT NULL,       -- Quan hệ RECEIVE với JOB_POSTING
    ResumeID            INT             NOT NULL,       -- Quan hệ USE với RESUME
    Applied_Date        DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status              ENUM('Submitted','Reviewing','Interviewing','Offered','Accepted','Rejected','Withdrawn')
                                        NOT NULL DEFAULT 'Submitted',
    Cover_Letter        TEXT            NULL,
    Processing_Days     INT             NULL,           -- Derived attribute (nét đứt trên EERD)
    CONSTRAINT PK_APPLICATION       PRIMARY KEY (ApplicationID),
    CONSTRAINT FK_APP_Job           FOREIGN KEY (JobID)
        REFERENCES JOB_POSTING(JobID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT FK_APP_Resume        FOREIGN KEY (ResumeID)
        REFERENCES RESUME(ResumeID)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT CK_APP_ProcDays      CHECK (Processing_Days IS NULL OR Processing_Days >= 0)
) ENGINE=InnoDB;

-- 17. INTERVIEW_SCHEDULE (Thực thể yếu phụ thuộc APPLICATION qua Has_Interview 1:N)
CREATE TABLE INTERVIEW_SCHEDULE (
    ApplicationID       INT             NOT NULL,
    Round_Number        INT             NOT NULL,       -- Partial key
    Schedule_Time       DATETIME        NOT NULL,
    Interview_Format    ENUM('Online','In-person','Phone') NOT NULL DEFAULT 'Online',
    Interviewer_Name    VARCHAR(255)    NULL,
    -- Thuộc tính phức hợp Location (Room, Floor, Address)
    Room                VARCHAR(50)     NULL,
    Floor               VARCHAR(50)     NULL,
    Address             VARCHAR(500)    NULL,
    CONSTRAINT PK_INTERVIEW_SCHED   PRIMARY KEY (ApplicationID, Round_Number),
    CONSTRAINT FK_IS_Application    FOREIGN KEY (ApplicationID)
        REFERENCES APPLICATION(ApplicationID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_IS_Round          CHECK (Round_Number >= 1)
) ENGINE=InnoDB;

-- NHÓM 7: ĐÁNH GIÁ & TƯƠNG TÁC (3 BẢNG: COMPANY_REVIEW, FOLLOWS, SAVES)

-- 18. COMPANY_REVIEW (Đánh giá công ty: CANDIDATE 1-N WRITE, COMPANY 1-N RECEIVE)
CREATE TABLE COMPANY_REVIEW (
    ReviewID            INT             NOT NULL AUTO_INCREMENT,
    CandidateID         INT             NOT NULL,
    CompanyID           INT             NOT NULL,
    Review_Date         DATE            NOT NULL DEFAULT (CURRENT_DATE),
    Title               VARCHAR(255)    NOT NULL,
    Comment             TEXT            NOT NULL,
    Rating              TINYINT         NOT NULL,
    CONSTRAINT PK_COMPANY_REVIEW    PRIMARY KEY (ReviewID),
    CONSTRAINT UQ_REV_Once          UNIQUE (CompanyID, CandidateID),
    CONSTRAINT FK_REV_Candidate     FOREIGN KEY (CandidateID)
        REFERENCES CANDIDATE(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_REV_Company       FOREIGN KEY (CompanyID)
        REFERENCES COMPANY(CompanyID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT CK_REV_Rating        CHECK (Rating BETWEEN 1 AND 5)
) ENGINE=InnoDB;

-- 19. FOLLOWS (Quan hệ M:N FOLLOWS giữa CANDIDATE và COMPANY kèm Follow_Date)
CREATE TABLE FOLLOWS (
    CandidateID         INT             NOT NULL,
    CompanyID           INT             NOT NULL,
    Follow_Date         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_FOLLOWS           PRIMARY KEY (CandidateID, CompanyID),
    CONSTRAINT FK_FOL_Candidate     FOREIGN KEY (CandidateID)
        REFERENCES CANDIDATE(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_FOL_Company       FOREIGN KEY (CompanyID)
        REFERENCES COMPANY(CompanyID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- 20. SAVES (Quan hệ M:N SAVES giữa CANDIDATE và JOB_POSTING kèm Saved_Date)
CREATE TABLE SAVES (
    CandidateID         INT             NOT NULL,
    JobID               INT             NOT NULL,
    Saved_Date          DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_SAVES             PRIMARY KEY (CandidateID, JobID),
    CONSTRAINT FK_SAV_Candidate     FOREIGN KEY (CandidateID)
        REFERENCES CANDIDATE(UserID)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT FK_SAV_Job           FOREIGN KEY (JobID)
        REFERENCES JOB_POSTING(JobID)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- SECONDARY INDEXES HỖ TRỢ TRUY VẤN MỤC 2.3 & TÍCH HỢP ỨNG DỤNG MỤC 3
CREATE INDEX IDX_JOB_Status_Posted      ON JOB_POSTING (Status, Posted_Date DESC);
CREATE INDEX IDX_JOB_Company_Status     ON JOB_POSTING (CompanyID, Status);
CREATE INDEX IDX_JOB_SalaryMax          ON JOB_POSTING (SalaryMax DESC);
CREATE INDEX IDX_COMP_Industry_City     ON COMPANY (MainIndustryID, City);
CREATE INDEX IDX_RES_Candidate          ON RESUME (CandidateID);
CREATE INDEX IDX_APP_Job_Status         ON APPLICATION (JobID, Status);
CREATE INDEX IDX_APP_Resume             ON APPLICATION (ResumeID);

-- RÀNG BUỘC NGỮ NGHĨA MỤC 1.1 (ASSIGNMENT 1) KHÔNG THỂ ÉP TRONG CREATE TABLE
DELIMITER $$

-- 1. Chuyên biệt hóa rời nhau (Disjoint Specialization '= d': USER -> CANDIDATE / EMPLOYER)
DROP TRIGGER IF EXISTS trg_1_1_candidate_disjoint_insert$$
CREATE TRIGGER trg_1_1_candidate_disjoint_insert
BEFORE INSERT ON CANDIDATE
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM EMPLOYER WHERE UserID = NEW.UserID) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[CONFLICT] User is already registered as an Employer (disjoint specialization).';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_1_1_candidate_disjoint_update$$
CREATE TRIGGER trg_1_1_candidate_disjoint_update
BEFORE UPDATE ON CANDIDATE
FOR EACH ROW
BEGIN
    IF NEW.UserID <> OLD.UserID AND EXISTS (SELECT 1 FROM EMPLOYER WHERE UserID = NEW.UserID) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[CONFLICT] User is already registered as an Employer (disjoint specialization).';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_1_1_employer_disjoint_insert$$
CREATE TRIGGER trg_1_1_employer_disjoint_insert
BEFORE INSERT ON EMPLOYER
FOR EACH ROW
BEGIN
    IF EXISTS (SELECT 1 FROM CANDIDATE WHERE UserID = NEW.UserID) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[CONFLICT] User is already registered as a Candidate (disjoint specialization).';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_1_1_employer_disjoint_update$$
CREATE TRIGGER trg_1_1_employer_disjoint_update
BEFORE UPDATE ON EMPLOYER
FOR EACH ROW
BEGIN
    IF NEW.UserID <> OLD.UserID AND EXISTS (SELECT 1 FROM CANDIDATE WHERE UserID = NEW.UserID) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[CONFLICT] User is already registered as a Candidate (disjoint specialization).';
    END IF;
END$$

-- 2. Cây phân cấp INDUSTRY & JOB_CATEGORY không chứa chu trình (DAG Acyclicity)
DROP TRIGGER IF EXISTS trg_1_1_industry_dag_before_insert$$
CREATE TRIGGER trg_1_1_industry_dag_before_insert
BEFORE INSERT ON INDUSTRY
FOR EACH ROW
BEGIN
    DECLARE v_curr INT DEFAULT NEW.ParentID;
    DECLARE v_hops INT DEFAULT 0;

    IF NEW.IndustryID IS NOT NULL AND NEW.ParentID = NEW.IndustryID THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] INDUSTRY hierarchy cannot reference itself or form a cycle.';
    END IF;

    WHILE v_curr IS NOT NULL AND v_hops < 50 DO
        IF NEW.IndustryID IS NOT NULL AND v_curr = NEW.IndustryID THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] INDUSTRY hierarchy cannot reference itself or form a cycle.';
        END IF;
        SELECT ParentID INTO v_curr FROM INDUSTRY WHERE IndustryID = v_curr;
        SET v_hops = v_hops + 1;
    END WHILE;
END$$

DROP TRIGGER IF EXISTS trg_1_1_industry_dag_before_update$$
CREATE TRIGGER trg_1_1_industry_dag_before_update
BEFORE UPDATE ON INDUSTRY
FOR EACH ROW
BEGIN
    DECLARE v_curr INT DEFAULT NEW.ParentID;
    DECLARE v_hops INT DEFAULT 0;

    WHILE v_curr IS NOT NULL AND v_hops < 50 DO
        IF v_curr = NEW.IndustryID THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] INDUSTRY hierarchy cannot reference itself or form a cycle.';
        END IF;
        SELECT ParentID INTO v_curr FROM INDUSTRY WHERE IndustryID = v_curr;
        SET v_hops = v_hops + 1;
    END WHILE;
END$$

DROP TRIGGER IF EXISTS trg_1_1_category_dag_before_insert$$
CREATE TRIGGER trg_1_1_category_dag_before_insert
BEFORE INSERT ON JOB_CATEGORY
FOR EACH ROW
BEGIN
    DECLARE v_curr INT DEFAULT NEW.ParentID;
    DECLARE v_hops INT DEFAULT 0;

    IF NEW.CategoryID IS NOT NULL AND NEW.ParentID = NEW.CategoryID THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] JOB_CATEGORY hierarchy cannot reference itself or form a cycle.';
    END IF;

    WHILE v_curr IS NOT NULL AND v_hops < 50 DO
        IF NEW.CategoryID IS NOT NULL AND v_curr = NEW.CategoryID THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] JOB_CATEGORY hierarchy cannot reference itself or form a cycle.';
        END IF;
        SELECT ParentID INTO v_curr FROM JOB_CATEGORY WHERE CategoryID = v_curr;
        SET v_hops = v_hops + 1;
    END WHILE;
END$$

DROP TRIGGER IF EXISTS trg_1_1_category_dag_before_update$$
CREATE TRIGGER trg_1_1_category_dag_before_update
BEFORE UPDATE ON JOB_CATEGORY
FOR EACH ROW
BEGIN
    DECLARE v_curr INT DEFAULT NEW.ParentID;
    DECLARE v_hops INT DEFAULT 0;

    WHILE v_curr IS NOT NULL AND v_hops < 50 DO
        IF v_curr = NEW.CategoryID THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = '[VALIDATION] JOB_CATEGORY hierarchy cannot reference itself or form a cycle.';
        END IF;
        SELECT ParentID INTO v_curr FROM JOB_CATEGORY WHERE CategoryID = v_curr;
        SET v_hops = v_hops + 1;
    END WHILE;
END$$

-- 3. Ứng viên chỉ được đánh giá công ty khi đã từng ứng tuyển vào công ty đó (Verified Review Eligibility)
DROP TRIGGER IF EXISTS trg_1_1_review_verified_before_insert$$
CREATE TRIGGER trg_1_1_review_verified_before_insert
BEFORE INSERT ON COMPANY_REVIEW
FOR EACH ROW
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM APPLICATION a
        INNER JOIN RESUME r ON a.ResumeID = r.ResumeID
        INNER JOIN JOB_POSTING jp ON a.JobID = jp.JobID
        WHERE r.CandidateID = NEW.CandidateID
          AND jp.CompanyID = NEW.CompanyID
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Candidate must apply to this company before posting a review.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_1_1_review_verified_before_update$$
CREATE TRIGGER trg_1_1_review_verified_before_update
BEFORE UPDATE ON COMPANY_REVIEW
FOR EACH ROW
BEGIN
    IF (NEW.CandidateID <> OLD.CandidateID OR NEW.CompanyID <> OLD.CompanyID)
       AND NOT EXISTS (
        SELECT 1
        FROM APPLICATION a
        INNER JOIN RESUME r ON a.ResumeID = r.ResumeID
        INNER JOIN JOB_POSTING jp ON a.JobID = jp.JobID
        WHERE r.CandidateID = NEW.CandidateID
          AND jp.CompanyID = NEW.CompanyID
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[FORBIDDEN] Candidate must apply to this company before posting a review.';
    END IF;
END$$

-- 4. Thứ tự thời gian lịch phỏng vấn: Schedule_Time > Applied_Date và tăng dần theo Round_Number
DROP TRIGGER IF EXISTS trg_1_1_interview_chronology_before_insert$$
CREATE TRIGGER trg_1_1_interview_chronology_before_insert
BEFORE INSERT ON INTERVIEW_SCHEDULE
FOR EACH ROW
BEGIN
    DECLARE v_applied_date DATETIME DEFAULT NULL;
    DECLARE v_prev_time    DATETIME DEFAULT NULL;
    DECLARE v_next_time    DATETIME DEFAULT NULL;

    SELECT Applied_Date INTO v_applied_date
    FROM APPLICATION
    WHERE ApplicationID = NEW.ApplicationID;

    IF v_applied_date IS NOT NULL AND NEW.Schedule_Time <= v_applied_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Interview Schedule_Time must be after Application Applied_Date.';
    END IF;

    SELECT MAX(Schedule_Time) INTO v_prev_time
    FROM INTERVIEW_SCHEDULE
    WHERE ApplicationID = NEW.ApplicationID
      AND Round_Number < NEW.Round_Number;

    IF v_prev_time IS NOT NULL AND NEW.Schedule_Time <= v_prev_time THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Interview Schedule_Time must be later than previous rounds.';
    END IF;

    SELECT MIN(Schedule_Time) INTO v_next_time
    FROM INTERVIEW_SCHEDULE
    WHERE ApplicationID = NEW.ApplicationID
      AND Round_Number > NEW.Round_Number;

    IF v_next_time IS NOT NULL AND NEW.Schedule_Time >= v_next_time THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Interview Schedule_Time must be earlier than subsequent rounds.';
    END IF;
END$$

DROP TRIGGER IF EXISTS trg_1_1_interview_chronology_before_update$$
CREATE TRIGGER trg_1_1_interview_chronology_before_update
BEFORE UPDATE ON INTERVIEW_SCHEDULE
FOR EACH ROW
BEGIN
    DECLARE v_applied_date DATETIME DEFAULT NULL;
    DECLARE v_prev_time    DATETIME DEFAULT NULL;
    DECLARE v_next_time    DATETIME DEFAULT NULL;

    SELECT Applied_Date INTO v_applied_date
    FROM APPLICATION
    WHERE ApplicationID = NEW.ApplicationID;

    IF v_applied_date IS NOT NULL AND NEW.Schedule_Time <= v_applied_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Interview Schedule_Time must be after Application Applied_Date.';
    END IF;

    SELECT MAX(Schedule_Time) INTO v_prev_time
    FROM INTERVIEW_SCHEDULE
    WHERE ApplicationID = NEW.ApplicationID
      AND Round_Number < NEW.Round_Number
      AND NOT (ApplicationID = OLD.ApplicationID AND Round_Number = OLD.Round_Number);

    IF v_prev_time IS NOT NULL AND NEW.Schedule_Time <= v_prev_time THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Interview Schedule_Time must be later than previous rounds.';
    END IF;

    SELECT MIN(Schedule_Time) INTO v_next_time
    FROM INTERVIEW_SCHEDULE
    WHERE ApplicationID = NEW.ApplicationID
      AND Round_Number > NEW.Round_Number
      AND NOT (ApplicationID = OLD.ApplicationID AND Round_Number = OLD.Round_Number);

    IF v_next_time IS NOT NULL AND NEW.Schedule_Time >= v_next_time THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = '[VALIDATION] Interview Schedule_Time must be earlier than subsequent rounds.';
    END IF;
END$$

DELIMITER ;
