export type JobLevel =
  | 'Intern'
  | 'Fresher'
  | 'Junior'
  | 'Mid-level'
  | 'Senior'
  | 'Leader'
  | 'Manager'
  | 'Director';

export type EmploymentType =
  | 'Full-time'
  | 'Part-time'
  | 'Contract'
  | 'Internship'
  | 'Freelance';

export type JobStatus = 'Draft' | 'Active' | 'Paused' | 'Closed' | 'Expired';

export type ApplicationStatus =
  | 'Submitted'
  | 'Reviewing'
  | 'Interviewing'
  | 'Offered'
  | 'Accepted'
  | 'Rejected'
  | 'Withdrawn';

export interface CompanyLookup {
  CompanyID: number;
  Company_Name: string;
  City: string | null;
  VerifiedStatus: string;
  Open_Positions: number;
  MainIndustryID: number;
}

export interface EmployerLookup {
  EmployerID: number;
  FullName: string;
  Email: string;
  CompanyID: number;
  Company_Name: string;
  Work_Position: string | null;
  Business_License_Status: string;
}

export interface CategoryLookup {
  CategoryID: number;
  CategoryName: string;
  Level: number;
  ParentID: number | null;
}

export interface IndustryLookup {
  IndustryID: number;
  IndustryCode: string;
  IndustryName: string;
  Level: number;
  JobCount: number;
}

export interface CandidateLookup {
  CandidateID: number;
  FullName: string;
  Years_Of_Experience: number;
  Expected_Position: string | null;
  Wage_Min: number | null;
  Wage_Max: number | null;
}

export interface ResumeLookup {
  ResumeID: number;
  CandidateID: number;
  CandidateName: string;
  Title: string;
  Resume_Type: string;
  Is_Default: number;
  Total_Years_Experience: number;
}

export interface LookupsResponse {
  companies: CompanyLookup[];
  employers: EmployerLookup[];
  categories: CategoryLookup[];
  industries: IndustryLookup[];
  candidates: CandidateLookup[];
  resumes: ResumeLookup[];
}

export interface JobPostingRow {
  JobID: number;
  Title: string;
  JobLevel: JobLevel;
  SalaryMin: number | null;
  SalaryMax: number | null;
  IsNegotiable: number;
  EmploymentType: EmploymentType;
  WorkingHours: string | null;
  Work_Address: string;
  Posted_Date: string;
  Status: JobStatus;
  Applicant_Count: number;
  CompanyID: number;
  EmployerID: number;
  Company_Name: string;
  LogoURL: string | null;
  CompanyVerifiedStatus: string;
  Categories: string | null;
  RequiredSkills: string | null;
}

export interface JobDetail extends JobPostingRow {
  Description: string;
  Requirement: string | null;
  primary_category_id: number | null;
}

export interface JobCreateInput {
  company_id: number;
  employer_id: number;
  title: string;
  job_level: JobLevel;
  salary_min: number | null;
  salary_max: number | null;
  work_address: string;
  is_negotiable: number;
  employment_type: EmploymentType;
  working_hours: string | null;
  status: JobStatus;
  description: string;
  requirement: string | null;
  category_id: number;
}

export interface JobUpdateInput {
  employer_id: number;
  title: string;
  job_level: JobLevel;
  salary_min: number | null;
  salary_max: number | null;
  work_address: string;
  is_negotiable: number;
  employment_type: EmploymentType;
  working_hours: string | null;
  status: JobStatus;
  description: string;
  requirement: string | null;
  category_id: number | null;
}

export interface CompanyAnalyticsRow {
  CompanyID: number;
  Company_Name: string;
  City: string | null;
  MainIndustry: string;
  Open_Positions: number;
  Follower_Count: number;
  TotalJobsInPeriod: number;
  TotalApplications: number;
  OfferedOrAcceptedCount: number;
  AvgMaxSalary: number;
  HighestMaxSalary: number;
}

export interface ApplicationRow {
  ApplicationID: number;
  JobID: number;
  JobTitle: string;
  JobStatus: JobStatus;
  Company_Name: string;
  ResumeID: number;
  ResumeTitle: string;
  CandidateID: number;
  CandidateName: string;
  Applied_Date: string;
  Status: ApplicationStatus;
  Cover_Letter: string | null;
  Processing_Days: number | null;
}

export interface ApplicationCreateInput {
  job_id: number;
  resume_id: number;
  status: ApplicationStatus;
  cover_letter: string | null;
}

export interface ApplicationUpdateInput {
  job_id: number;
  resume_id: number;
  status: ApplicationStatus;
  cover_letter: string | null;
}
