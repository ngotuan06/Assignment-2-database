-- ==============================================================================
-- ASSIGNMENT 2 - DATABASE SYSTEMS (CO2013 - HCMUT) - CLASS CC03 - GROUP 2
-- FILE: sql_base/02_seed_chot.sql
-- MỤC 1.2: DỮ LIỆU MẪU CÓ NGHĨA (>= 5 DÒNG CHO TẤT CẢ 20 BẢNG TRONG recruitment_db)
-- Mật khẩu mẫu chung của các tài khoản: Password@123 (Bcrypt hash chuẩn)
-- ==============================================================================

USE recruitment_db;

-- 1. INDUSTRY (6 dòng; JobCount khớp tổng Open_Positions của COMPANY thuộc ngành đó)
-- Active jobs theo ngành: Ind 1 (Comp 1:2 + Comp 6:1 = 3), Ind 2 (Comp 3:1 = 1),
-- Ind 3 (Comp 4:1 = 1), Ind 4 (Comp 2:1 = 1), Ind 5 (0), Ind 6 (Comp 5:0 = 0)
INSERT INTO INDUSTRY (IndustryID, IndustryCode, IndustryName, Level, JobCount, ParentID) VALUES
(1, 'IT_SW',   'Information Technology & Software', 1, 3, NULL),
(2, 'FINTECH', 'Financial Technology (FinTech)',    1, 1, NULL),
(3, 'ECOM',    'E-Commerce & Retail Tech',          1, 1, NULL),
(4, 'AI_DATA', 'Artificial Intelligence & Data',    2, 1, 1),
(5, 'EDTECH',  'Education Technology (EdTech)',     1, 0, NULL),
(6, 'TELECOM', 'Telecommunications & Cloud',        1, 0, NULL);

-- 2. JOB_CATEGORY (6 dòng; Level khớp độ sâu phân cấp)
INSERT INTO JOB_CATEGORY (CategoryID, CategoryName, Level, ParentID) VALUES
(1, 'Software Engineering', 1, NULL),
(2, 'Data & AI',            1, NULL),
(3, 'Product & QA',         1, NULL),
(4, 'Backend Development',  2, 1),
(5, 'Frontend Development', 2, 1),
(6, 'DevOps & Cloud',       2, 1);

-- 3. SKILL (10 dòng)
INSERT INTO SKILL (SkillID, SkillName) VALUES
(1,  'Python'),
(2,  'FastAPI'),
(3,  'MySQL'),
(4,  'React'),
(5,  'TypeScript'),
(6,  'Docker'),
(7,  'Kubernetes'),
(8,  'Java'),
(9,  'Spring Boot'),
(10, 'Machine Learning');

-- 4. USER (12 dòng: 1..6 là Candidate, 7..12 là Employer)
-- Bcrypt hash cho 'Password@123': $2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e
INSERT INTO `USER` (UserID, Email, Password, First_Name, Last_Name, Gender, Account_Status, TwoFA_Status, Created_At) VALUES
(1,  'an.nguyen@student.hcmut.edu.vn',   '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'An',    'Nguyễn Văn',   'Male',   'Active',  1, '2025-01-10 08:30:00'),
(2,  'binh.tran@gmail.com',              '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Bình',  'Trần Thị',     'Female', 'Active',  0, '2025-01-12 09:15:00'),
(3,  'cuong.le@gmail.com',               '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Cường', 'Lê Hoàng',     'Male',   'Active',  1, '2025-01-15 10:00:00'),
(4,  'dung.pham@gmail.com',              '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Dung',  'Phạm Ngọc',    'Female', 'Active',  0, '2025-01-18 14:20:00'),
(5,  'hieu.vo@student.hcmut.edu.vn',     '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Hiếu',  'Võ Minh',      'Male',   'Active',  0, '2025-01-20 16:45:00'),
(6,  'khanh.do@gmail.com',               '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Khánh', 'Đỗ Gia',       'Female', 'Active',  1, '2025-01-22 11:10:00'),
(7,  'hr.fpt@fpt-software.vn',           '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Lan',   'Hoàng Thu',    'Female', 'Active',  1, '2025-01-05 08:00:00'),
(8,  'talent.vng@vng.com.vn',            '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Minh',  'Đặng Quốc',    'Male',   'Active',  1, '2025-01-06 08:30:00'),
(9,  'careers@momo.vn',                  '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Ngọc',  'Bùi Thanh',    'Female', 'Active',  1, '2025-01-07 09:00:00'),
(10, 'recruit@shopee.vn',                '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Quân',  'Trương Anh',   'Male',   'Active',  0, '2025-01-08 09:30:00'),
(11, 'hr@kms-technology.com',            '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Thảo',  'Lý Phương',    'Female', 'Active',  1, '2025-01-09 10:00:00'),
(12, 'hr.pending@viettel-digital.vn',    '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj4oL9S0bK1e', 'Tuấn',  'Phan Đình',    'Male',   'Active',  0, '2025-01-10 10:30:00');

-- 5. USER_PHONE (13 dòng)
INSERT INTO USER_PHONE (UserID, Phone_Number) VALUES
(1,  '0901234561'),
(1,  '0987654321'),
(2,  '0901234562'),
(3,  '0901234563'),
(4,  '0901234564'),
(5,  '0901234565'),
(6,  '0901234566'),
(7,  '0912345671'),
(8,  '0912345672'),
(9,  '0912345673'),
(10, '0912345674'),
(11, '0912345675'),
(12, '0912345676');

-- 6. CANDIDATE (6 dòng)
INSERT INTO CANDIDATE (UserID, Years_Of_Experience, Is_Verified, Job_Search_Status, Allow_Job_Suggestion, Wage_Min, Wage_Max, Expected_Position, Target_Industry) VALUES
(1, 2.8, 1, 'Actively Looking',      1, 22000000.00, 35000000.00, 'Backend Python / FastAPI Engineer', 'Information Technology & Software'),
(2, 2.0, 1, 'Actively Looking',      1, 18000000.00, 28000000.00, 'Data Analyst / AI Engineer',        'Artificial Intelligence & Data'),
(3, 4.0, 1, 'Open to Opportunities', 1, 35000000.00, 55000000.00, 'Senior DevOps / Cloud Engineer',    'Information Technology & Software'),
(4, 1.5, 1, 'Actively Looking',      1, 15000000.00, 24000000.00, 'Frontend React / TypeScript Dev',   'E-Commerce & Retail Tech'),
(5, 0.5, 0, 'Actively Looking',      1,  8000000.00, 14000000.00, 'Fresher Java Backend Developer',    'Financial Technology (FinTech)'),
(6, 3.0, 1, 'Not Looking',           0, 28000000.00, 42000000.00, 'Product QA Lead',                   'Information Technology & Software');

-- 7. COMPANY (6 dòng; Follower_Count khớp FOLLOWS, Open_Positions khớp JOB_POSTING Status='Active')
INSERT INTO COMPANY (CompanyID, Company_Name, Founded_Year, CompanySize, Website, Description, LogoURL, VerifiedStatus, Follower_Count, Open_Positions, Street, Ward, City, MainIndustryID) VALUES
(1, 'FPT Software',         1999, '5001+',     'https://fptsoftware.com',    'Doanh nghiệp xuất khẩu phần mềm và chuyển đổi số hàng đầu Việt Nam.', 'https://cdn.topcv.vn/logos/fpt.png',     'Verified', 2, 2, 'Lô T2 Đường D1, Khu Công nghệ cao', 'Phường Tân Phú',     'TP. Hồ Chí Minh', 1),
(2, 'VNG Corporation',      2004, '1001-5000', 'https://vng.com.vn',         'Tập đoàn công nghệ kỳ lân về nền tảng số, AI và điện toán đám mây.',  'https://cdn.topcv.vn/logos/vng.png',     'Verified', 1, 1, 'Z06 Đường số 13, KCX Tân Thuận',    'Phường Tân Thuận Đông','TP. Hồ Chí Minh', 4),
(3, 'M_Service (MoMo)',     2007, '1001-5000', 'https://momo.vn',            'Siêu ứng dụng tài chính số và thanh toán điện tử hàng đầu Việt Nam.', 'https://cdn.topcv.vn/logos/momo.png',    'Verified', 1, 1, '8 Hoàng Văn Thái, Phú Mỹ Hưng',     'Phường Tân Phú',     'TP. Hồ Chí Minh', 2),
(4, 'Shopee Vietnam',       2015, '1001-5000', 'https://careers.shopee.vn',  'Nền tảng thương mại điện tử hàng đầu khu vực Đông Nam Á.',           'https://cdn.topcv.vn/logos/shopee.png',  'Verified', 1, 1, '29 Liễu Giai, Quận Ba Đình',        'Phường Ngọc Khánh',  'Hà Nội',          3),
(5, 'Viettel Digital',      2019, '501-1000',  'https://vietteldigital.vn',  'Tổng công ty Dịch vụ số Viettel phát triển hạ tầng FinTech & Cloud.', 'https://cdn.topcv.vn/logos/viettel.png', 'Pending',  0, 0, 'Số 1 Giang Văn Minh, Ba Đình',      'Phường Kim Mã',      'Hà Nội',          6),
(6, 'KMS Technology',       2009, '1001-5000', 'https://kms-technology.com', 'Công ty phát triển sản phẩm phần mềm, kiểm thử và tư vấn dữ liệu.',   'https://cdn.topcv.vn/logos/kms.png',     'Verified', 1, 1, '2 Tản Viên, Quận Tân Bình',         'Phường 2',           'TP. Hồ Chí Minh', 1);

-- 8. BRAND_PAGE (6 dòng - quan hệ 1:1 với COMPANY)
INSERT INTO BRAND_PAGE (PageID, CompanyID, BannerURL, IntroVideoURL) VALUES
(1, 1, 'https://cdn.topcv.vn/banners/fpt-banner.jpg',     'https://youtube.com/watch?v=fpt_intro'),
(2, 2, 'https://cdn.topcv.vn/banners/vng-banner.jpg',     'https://youtube.com/watch?v=vng_intro'),
(3, 3, 'https://cdn.topcv.vn/banners/momo-banner.jpg',    'https://youtube.com/watch?v=momo_intro'),
(4, 4, 'https://cdn.topcv.vn/banners/shopee-banner.jpg',  'https://youtube.com/watch?v=shopee_intro'),
(5, 5, 'https://cdn.topcv.vn/banners/viettel-banner.jpg', 'https://youtube.com/watch?v=viettel_intro'),
(6, 6, 'https://cdn.topcv.vn/banners/kms-banner.jpg',     'https://youtube.com/watch?v=kms_intro');

-- 9. EMPLOYER (6 dòng: UserID 7..12 ứng với CompanyID 1..6)
INSERT INTO EMPLOYER (UserID, CompanyID, Work_Position, Social_Account, Business_License_Status) VALUES
(7,  1, 'Lead Technical Recruiter',    'https://linkedin.com/in/lan-hoang-fpt',   'Verified'),
(8,  2, 'Talent Acquisition Manager',  'https://linkedin.com/in/minh-dang-vng',   'Verified'),
(9,  3, 'Senior HR Business Partner',  'https://linkedin.com/in/ngoc-bui-momo',   'Verified'),
(10, 4, 'Tech Recruitment Specialist', 'https://linkedin.com/in/quan-shopee',     'Verified'),
(11, 6, 'Engineering Talent Partner',  'https://linkedin.com/in/thao-kms',        'Verified'),
(12, 5, 'HR Specialist',               'https://linkedin.com/in/tuan-viettel',    'Pending');

-- 10. RESUME (7 dòng; Candidate 1 có 2 CV để test chống nộp trùng đơn bằng CV thứ 2 ở Mục 2.2.1)
INSERT INTO RESUME (ResumeID, CandidateID, Title, Summary, Certifications, File_Url, Resume_Type, Is_Public, Is_Default, Total_Years_Experience) VALUES
(1, 1, 'CV Backend Python & FastAPI - Nguyễn Văn An', 'Kỹ sư Backend chuyên Python, FastAPI, MySQL 8.0, Docker và thiết kế RESTful API hiệu năng cao.', 'AWS Certified Developer Associate (2024); IELTS 7.5', NULL, 'Profile', 1, 1, 2.8),
(2, 1, 'CV Fullstack Python React - Nguyễn Văn An',   'Phiên bản CV ứng tuyển vị trí Fullstack Python, FastAPI, React và TypeScript.',                 'AWS Certified Developer Associate (2024)',            'https://storage.topcv.vn/cv/an_fullstack.pdf', 'File', 0, 0, 1.0),
(3, 2, 'CV Data & Machine Learning - Trần Thị Bình',  'Chuyên viên phân tích dữ liệu thành thạo Python, Machine Learning, SQL và MySQL.',               'Google Data Analytics Professional Certificate',      NULL, 'Profile', 1, 1, 2.0),
(4, 3, 'CV Senior DevOps Cloud - Lê Hoàng Cường',     '4 năm vận hành hạ tầng Kubernetes, Docker, CI/CD, Python automation và MySQL HA.',               'Certified Kubernetes Administrator (CKA)',            'https://storage.topcv.vn/cv/cuong_devops.pdf', 'File', 1, 1, 4.0),
(5, 4, 'CV Frontend React TypeScript - Phạm Ngọc Dung','Phát triển giao diện Web chuẩn UX với React, TypeScript, tối ưu hiệu năng trình duyệt.',        'Meta Front-End Developer Certificate; TOEIC 865',     NULL, 'Profile', 1, 1, 1.5),
(6, 5, 'CV Fresher Java Spring Boot - Võ Minh Hiếu',  'Sinh viên mới tốt nghiệp Bách Khoa nắm vững Java, Spring Boot, SQL và MySQL.',                   'Oracle Certified Foundations Associate Java',         NULL, 'Profile', 1, 1, 0.5),
(7, 6, 'CV Automation QA Engineer - Đỗ Gia Khánh',    '3 năm kiểm thử tự động API/UI với Python, Pytest, SQL và quản lý chất lượng phần mềm.',          'ISTQB Certified Tester Foundation Level (CTFL)',      'https://storage.topcv.vn/cv/khanh_qa.pdf', 'File', 1, 1, 3.0);

-- 11. WORK_EXPERIENCE (8 dòng; ResumeID = 1 có 2 khoảng thời gian chồng lấp 6 tháng:
--     2023-01-01..2024-06-30 [18 tháng] và 2024-01-01..2025-09-30 [21 tháng] -> gộp chuẩn = 33 tháng!)
INSERT INTO WORK_EXPERIENCE (ResumeID, Exp_Order, Company_Name, Position, Start_Date, End_Date, Description) VALUES
(1, 1, 'Tiki Corporation',      'Junior Python Backend Developer', '2023-01-01', '2024-06-30', 'Xây dựng dịch vụ quản lý đơn hàng bằng Python, FastAPI, MySQL và Docker.'),
(1, 2, 'ZaloPay FinTech Studio','Backend Engineer (Contract)',     '2024-01-01', '2025-09-30', 'Tối ưu Stored Procedures MySQL, API thanh toán FastAPI và hàng đợi bất đồng bộ.'),
(2, 1, 'Freelance Web Studio',  'Fullstack Python/React Dev',      '2024-01-01', '2024-12-31', 'Phát triển cổng thông tin nội bộ bằng FastAPI, React và TypeScript.'),
(3, 1, 'ACB Digital Lab',       'Data & ML Engineer',              '2023-06-01', '2025-05-31', 'Xây dựng mô hình gợi ý việc làm bằng Python, Machine Learning và SQL.'),
(4, 1, 'CMC Cloud',             'Senior DevOps Engineer',          '2021-06-01', '2025-05-31', 'Quản trị cụm Kubernetes, Docker, giám sát MySQL và tự động hóa triển khai.'),
(5, 1, 'Haravan Tech',          'Frontend React Developer',        '2023-09-01', '2025-02-28', 'Phát triển hệ thống quản trị bán hàng bằng React và TypeScript.'),
(6, 1, 'FPT Software Academy',  'Java Backend Intern',             '2024-07-01', '2024-12-31', 'Thực tập phát triển microservice với Java, Spring Boot và MySQL.'),
(7, 1, 'NashTech Vietnam',      'QA Automation Engineer',          '2022-03-01', '2025-02-28', 'Thiết kế bộ kiểm thử tự động cho REST API bằng Python và SQL.');

-- 12. EDUCATION (7 dòng)
INSERT INTO EDUCATION (ResumeID, Edu_Order, School_Name, Major, Start_Date, End_Date) VALUES
(1, 1, 'Trường Đại học Bách Khoa - ĐHQG TP.HCM (HCMUT)', 'Khoa học Máy tính',          '2019-09-01', '2023-06-30'),
(2, 1, 'Trường Đại học Bách Khoa - ĐHQG TP.HCM (HCMUT)', 'Khoa học Máy tính',          '2019-09-01', '2023-06-30'),
(3, 1, 'Trường Đại học Khoa học Tự nhiên - ĐHQG TP.HCM', 'Khoa học Dữ liệu',           '2019-09-01', '2023-06-30'),
(4, 1, 'Trường Đại học Công nghệ Thông tin (UIT)',       'Mạng máy tính & Truyền thông','2017-09-01', '2021-06-30'),
(5, 1, 'Trường Đại học Bách Khoa Hà Nội (HUST)',         'Kỹ thuật Phần mềm',          '2020-09-01', '2024-06-30'),
(6, 1, 'Trường Đại học Bách Khoa - ĐHQG TP.HCM (HCMUT)', 'Kỹ thuật Máy tính',          '2021-09-01', '2025-06-30'),
(7, 1, 'Trường Đại học Sư phạm Kỹ thuật TP.HCM',         'Công nghệ Thông tin',        '2018-09-01', '2022-06-30');

-- 13. JOB_POSTING (8 dòng: 6 Active, 1 Closed, 1 Draft; Applicant_Count khớp đơn <> 'Withdrawn')
INSERT INTO JOB_POSTING (JobID, CompanyID, EmployerID, Title, JobLevel, SalaryMin, SalaryMax, Work_Address, IsNegotiable, EmploymentType, WorkingHours, Posted_Date, Status, Description, Requirement, Applicant_Count) VALUES
(1, 1, 7,  'Backend Software Engineer (Python / FastAPI / MySQL)', 'Mid-level', 22000000.00, 38000000.00, 'Lô T2 Đường D1, Khu Công nghệ cao, TP. Thủ Đức, TP. Hồ Chí Minh', 0, 'Full-time',  'Thứ 2 - Thứ 6 (08:30 - 17:30)', '2026-03-01 09:00:00', 'Active', 'Phát triển hệ thống Backend tuyển dụng trực tuyến bằng Python, FastAPI, Docker và MySQL 8.0.', 'Từ 2 năm kinh nghiệm Python/FastAPI; nắm vững thiết kế CSDL, Stored Procedure và Trigger MySQL.', 2),
(2, 1, 7,  'DevOps & Kubernetes Platform Engineer',                'Senior',    35000000.00, 55000000.00, 'Tòa nhà FPT Tân Thuận, Quận 7, TP. Hồ Chí Minh',                 0, 'Full-time',  'Thứ 2 - Thứ 6 (09:00 - 18:00)', '2026-03-03 10:00:00', 'Active', 'Xây dựng và vận hành cụm Kubernetes, CI/CD pipeline và giám sát hiệu năng hệ thống Cloud.',     'Thành thạo Docker, Kubernetes, Linux và tự động hóa bằng Python.',                                 1),
(3, 2, 8,  'AI & Machine Learning Engineer (Recommendation)',      'Junior',    20000000.00, 32000000.00, 'VNG Campus, Z06 Đường 13, Quận 7, TP. Hồ Chí Minh',              0, 'Full-time',  'Thứ 2 - Thứ 6 (Linh hoạt)',     '2026-03-05 14:00:00', 'Active', 'Nghiên cứu mô hình gợi ý việc làm phù hợp cho hàng triệu ứng viên trên nền tảng số.',         'Nắm vững Python, Machine Learning, SQL và xử lý dữ liệu lớn.',                                     1),
(4, 3, 9,  'Java Spring Boot Backend Engineer (Core Payment)',     'Fresher',   12000000.00, 18000000.00, '8 Hoàng Văn Thái, Phú Mỹ Hưng, Quận 7, TP. Hồ Chí Minh',          0, 'Full-time',  'Thứ 2 - Thứ 6 (08:30 - 18:00)', '2026-03-06 09:30:00', 'Active', 'Tham gia phát triển dịch vụ ví điện tử chịu tải cao bằng Java, Spring Boot và MySQL.',        'Tốt nghiệp CNTT, nắm chắc OOP, Java, Spring Boot và giao dịch CSDL.',                              1),
(5, 4, 10, 'Frontend Software Engineer (React / TypeScript)',      'Junior',    18000000.00, 28000000.00, 'Capital Place, 29 Liễu Giai, Quận Ba Đình, Hà Nội',               0, 'Full-time',  'Thứ 2 - Thứ 6 (09:00 - 18:30)', '2026-03-08 11:00:00', 'Active', 'Phát triển giao diện cổng tìm kiếm việc làm tốc độ cao với React 18 và TypeScript.',          'Có từ 1 năm kinh nghiệm React, TypeScript, RESTful API và tối ưu UI/UX.',                          1),
(6, 6, 11, 'Senior Automation QA Engineer (Python / API)',         'Senior',    NULL,        NULL,        '2 Tản Viên, Phường 2, Quận Tân Bình, TP. Hồ Chí Minh',            1, 'Full-time',  'Thứ 2 - Thứ 6 (08:30 - 17:30)', '2026-03-10 08:45:00', 'Active', 'Thiết kế framework kiểm thử tự động đầu-cuối cho hệ thống microservice quốc tế.',             'Từ 3 năm kinh nghiệm kiểm thử tự động Python, SQL và CI/CD.',                                      0),
(7, 2, 8,  'Data Engineering Intern (SQL & Python)',               'Intern',     5000000.00,  8000000.00, 'VNG Campus, Quận 7, TP. Hồ Chí Minh',                             0, 'Internship', 'Tối thiểu 4 ngày/tuần',         '2026-02-10 09:00:00', 'Closed', 'Hỗ trợ xây dựng pipeline làm sạch dữ liệu tuyển dụng và báo cáo phân tích.',                  'Sinh viên năm 3-4 ngành KHMT/KHDL, biết Python và SQL cơ bản.',                                    0),
(8, 1, 7,  'Draft Cloud Architect Posting (Chưa công bố)',         'Manager',   50000000.00, 80000000.00, 'Lô T2 Đường D1, Khu Công nghệ cao, TP. Thủ Đức, TP. Hồ Chí Minh', 0, 'Full-time',  'Thứ 2 - Thứ 6',                 '2026-03-12 15:00:00', 'Draft',  'Bản nháp tin tuyển dụng Kiến trúc sư đám mây phục vụ kiểm thử chức năng xóa tin sạch.',      '5+ năm thiết kế kiến trúc Cloud, Kubernetes và hệ phân tán.',                                      0);

-- 14. JOB_IN_CATEGORY (10 dòng)
INSERT INTO JOB_IN_CATEGORY (JobID, CategoryID) VALUES
(1, 1),
(1, 4),
(2, 6),
(3, 2),
(4, 4),
(5, 5),
(6, 3),
(7, 2),
(8, 1),
(8, 6);

-- 15. JOB_SKILL (18 dòng)
INSERT INTO JOB_SKILL (JobID, SkillID, RequiredLevel) VALUES
(1, 1,  'Expert'),
(1, 2,  'Advanced'),
(1, 3,  'Advanced'),
(1, 6,  'Intermediate'),
(2, 6,  'Expert'),
(2, 7,  'Expert'),
(2, 1,  'Intermediate'),
(3, 1,  'Advanced'),
(3, 10, 'Advanced'),
(3, 3,  'Intermediate'),
(4, 8,  'Advanced'),
(4, 9,  'Intermediate'),
(4, 3,  'Intermediate'),
(5, 4,  'Advanced'),
(5, 5,  'Advanced'),
(6, 1,  'Advanced'),
(6, 3,  'Intermediate'),
(7, 1,  'Beginner');

-- 16. APPLICATION (7 dòng: 6 đơn đang hoạt động <> 'Withdrawn' và 1 đơn 'Withdrawn' ở ApplicationID=7)
INSERT INTO APPLICATION (ApplicationID, JobID, ResumeID, Applied_Date, Status, Cover_Letter, Processing_Days) VALUES
(1, 1, 1, '2026-03-02 10:15:00', 'Interviewing', 'Em có 2.8 năm kinh nghiệm Python, FastAPI và MySQL 8.0 sát với yêu cầu của FPT Software.', 5),
(2, 1, 3, '2026-03-04 14:30:00', 'Reviewing',    'Mong muốn ứng tuyển vị trí Backend Python để phát triển dịch vụ dữ liệu quy mô lớn.',       3),
(3, 2, 4, '2026-03-04 09:20:00', 'Offered',      '4 năm kinh nghiệm vận hành Kubernetes & Docker sản phẩm thực tế, sẵn sàng nhận việc ngay.', 7),
(4, 3, 3, '2026-03-06 11:00:00', 'Interviewing', 'Đam mê bài toán hệ thống gợi ý việc làm bằng Machine Learning tại VNG.',                   4),
(5, 4, 6, '2026-03-07 16:00:00', 'Submitted',    'Em đã hoàn thành kỳ thực tập Java Spring Boot và mong muốn gắn bó lâu dài với MoMo.',      1),
(6, 5, 5, '2026-03-09 10:45:00', 'Accepted',     'Kinh nghiệm phát triển SPA với React và TypeScript cho nền tảng thương mại điện tử.',       6),
(7, 2, 1, '2026-03-05 08:00:00', 'Withdrawn',    'Ứng viên chủ động rút đơn do muốn tập trung vào vị trí Backend Python (Job #1).',          2);

-- 17. INTERVIEW_SCHEDULE (5 dòng)
INSERT INTO INTERVIEW_SCHEDULE (ApplicationID, Round_Number, Schedule_Time, Interview_Format, Interviewer_Name, Room, Floor, Address) VALUES
(1, 1, '2026-03-05 09:30:00', 'Online',    'KS. Nguyễn Quốc Bảo', 'Google Meet #FPT-01', NULL,     'https://meet.google.com/fpt-py-r1'),
(1, 2, '2026-03-09 14:00:00', 'In-person', 'ThS. Hoàng Thu Lan',  'Phòng Họp Lotus 3',   'Tầng 4', 'Lô T2 Đường D1, Khu Công nghệ cao, TP. Thủ Đức'),
(3, 1, '2026-03-06 15:00:00', 'Online',    'KS. Trần Minh Đức',   'Zoom #DEVOPS-01',     NULL,     'https://zoom.us/j/9988776655'),
(4, 1, '2026-03-08 10:00:00', 'In-person', 'TS. Đặng Quốc Minh',  'Phòng AI Lab 2',      'Tầng 6', 'VNG Campus, Z06 Đường 13, Quận 7, TP. Hồ Chí Minh'),
(6, 1, '2026-03-11 10:30:00', 'Online',    'KS. Trương Anh Quân', 'Teams #SHOPEE-FE',    NULL,     'https://teams.microsoft.com/l/meetup/shopee-fe');

-- 18. COMPANY_REVIEW (5 dòng)
INSERT INTO COMPANY_REVIEW (ReviewID, CandidateID, CompanyID, Review_Date, Title, Comment, Rating) VALUES
(1, 1, 1, '2026-03-10', 'Quy trình phỏng vấn chuyên nghiệp, bài toán thực tế',  'Đội ngũ kỹ thuật hỏi sâu về thiết kế CSDL, tối ưu truy vấn MySQL và kiến trúc FastAPI.', 5),
(2, 2, 2, '2026-03-11', 'Môi trường dữ liệu và AI rất mạnh tại Việt Nam',       'Văn phòng hiện đại, bài test Machine Learning sát thực tế sản phẩm lớn.',               5),
(3, 3, 1, '2026-03-11', 'Phúc lợi tốt, lộ trình kỹ thuật rõ ràng',              'Hạ tầng Cloud/Kubernetes quy mô lớn, HR hỗ trợ phản hồi nhanh chóng.',                  4),
(4, 4, 4, '2026-03-12', 'Tốc độ làm việc nhanh, học hỏi được nhiều về React',   'Quy trình review code kỹ lưỡng, nhiều thử thách tối ưu tải trang.',                     4),
(5, 5, 3, '2026-03-12', 'Môi trường thân thiện cho sinh viên mới ra trường',    'Mentor hướng dẫn tận tình về chuẩn bảo mật FinTech và Spring Boot.',                   5);

-- 19. FOLLOWS (6 dòng; khớp Follower_Count của COMPANY: Comp 1=2, Comp 2=1, Comp 3=1, Comp 4=1, Comp 6=1)
INSERT INTO FOLLOWS (CandidateID, CompanyID, Follow_Date) VALUES
(1, 1, '2026-02-20 08:00:00'),
(2, 1, '2026-02-21 09:30:00'),
(2, 2, '2026-02-22 10:15:00'),
(5, 3, '2026-02-25 14:00:00'),
(4, 4, '2026-02-26 16:20:00'),
(6, 6, '2026-02-28 11:45:00');

-- 20. SAVES (6 dòng)
INSERT INTO SAVES (CandidateID, JobID, Saved_Date) VALUES
(1, 1, '2026-03-01 12:00:00'),
(1, 3, '2026-03-05 18:00:00'),
(2, 3, '2026-03-05 19:30:00'),
(3, 2, '2026-03-03 20:00:00'),
(4, 5, '2026-03-08 21:15:00'),
(5, 4, '2026-03-06 22:00:00');
