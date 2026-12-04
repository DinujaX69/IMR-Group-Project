/* ============================================================================
   PUSL2019 - AI Projects and Services Freelancing Platform
   File 1 of 3 : Database + table definitions (DDL) with constraints
   Run order   : 01_schema.sql -> 02_sample_data.sql -> 03_programmability.sql
   Target      : Microsoft SQL Server 2017 or later (uses STRING_AGG)
   ============================================================================ */
IF DB_ID('AIFreelanceDB') IS NULL CREATE DATABASE AIFreelanceDB;
GO
USE AIFreelanceDB;
GO

-- Drop in dependency order so the script can be re-run safely
DROP TABLE IF EXISTS Dispute;
DROP TABLE IF EXISTS Review;
DROP TABLE IF EXISTS Payment;
DROP TABLE IF EXISTS Assignment;
DROP TABLE IF EXISTS Proposal;
DROP TABLE IF EXISTS ProjectRequirement;
DROP TABLE IF EXISTS Project;
DROP TABLE IF EXISTS FreelancerService;
DROP TABLE IF EXISTS FreelancerSkill;
DROP TABLE IF EXISTS AIService;
DROP TABLE IF EXISTS AISkill;
DROP TABLE IF EXISTS SkillCategory;
DROP TABLE IF EXISTS Client;
DROP TABLE IF EXISTS Freelancer;
DROP TABLE IF EXISTS Users;
GO

-- ---------------------------------------------------------------- Users ----
-- Login accounts for all four user types (Admin, Manager, Client, Freelancer)
CREATE TABLE Users (
    UserID        INT IDENTITY(1,1) CONSTRAINT PK_Users PRIMARY KEY,
    Email         NVARCHAR(150) NOT NULL CONSTRAINT UQ_Users_Email UNIQUE
                  CONSTRAINT CK_Users_Email CHECK (Email LIKE '%_@_%._%'),
    PasswordHash  VARCHAR(300)  NOT NULL,           -- scrypt "salt:hash" (never plain text)
    Role          VARCHAR(12)   NOT NULL
                  CONSTRAINT CK_Users_Role CHECK (Role IN ('Admin','Manager','Client','Freelancer')),
    IsActive      BIT           NOT NULL CONSTRAINT DF_Users_Active DEFAULT 1,
    CreatedAt     DATETIME2     NOT NULL CONSTRAINT DF_Users_Created DEFAULT SYSDATETIME()
);

CREATE TABLE Freelancer (
    FreelancerID    INT IDENTITY(1,1) CONSTRAINT PK_Freelancer PRIMARY KEY,
    UserID          INT NOT NULL CONSTRAINT UQ_Freelancer_User UNIQUE
                    CONSTRAINT FK_Freelancer_User REFERENCES Users(UserID),
    FullName        NVARCHAR(100) NOT NULL,
    Country         NVARCHAR(60)  NOT NULL,
    HourlyRate      DECIMAL(8,2)  NOT NULL CONSTRAINT CK_Freelancer_Rate CHECK (HourlyRate > 0),
    ExperienceYears TINYINT       NOT NULL CONSTRAINT DF_Freelancer_Exp DEFAULT 0,
    Bio             NVARCHAR(500) NULL,
    CreatedAt       DATETIME2     NOT NULL CONSTRAINT DF_Freelancer_Created DEFAULT SYSDATETIME()
);

CREATE TABLE Client (
    ClientID         INT IDENTITY(1,1) CONSTRAINT PK_Client PRIMARY KEY,
    UserID           INT NOT NULL CONSTRAINT UQ_Client_User UNIQUE
                     CONSTRAINT FK_Client_User REFERENCES Users(UserID),
    OrganizationName NVARCHAR(120) NOT NULL,
    ContactName      NVARCHAR(100) NOT NULL,
    Country          NVARCHAR(60)  NOT NULL,
    Industry         NVARCHAR(80)  NULL,
    CreatedAt        DATETIME2     NOT NULL CONSTRAINT DF_Client_Created DEFAULT SYSDATETIME()
);

-- ----------------------------------------------------- Skills & services ----
CREATE TABLE SkillCategory (
    CategoryID   INT IDENTITY(1,1) CONSTRAINT PK_SkillCategory PRIMARY KEY,
    CategoryName NVARCHAR(60) NOT NULL CONSTRAINT UQ_SkillCategory_Name UNIQUE,
    Description  NVARCHAR(250) NULL
);

CREATE TABLE AISkill (
    SkillID    INT IDENTITY(1,1) CONSTRAINT PK_AISkill PRIMARY KEY,
    SkillName  NVARCHAR(80) NOT NULL CONSTRAINT UQ_AISkill_Name UNIQUE,
    CategoryID INT NOT NULL CONSTRAINT FK_AISkill_Category REFERENCES SkillCategory(CategoryID)
);

-- M:N  Freelancer <-> AISkill
CREATE TABLE FreelancerSkill (
    FreelancerID     INT NOT NULL CONSTRAINT FK_FS_Freelancer REFERENCES Freelancer(FreelancerID) ON DELETE CASCADE,
    SkillID          INT NOT NULL CONSTRAINT FK_FS_Skill REFERENCES AISkill(SkillID),
    ProficiencyLevel VARCHAR(12) NOT NULL
                     CONSTRAINT CK_FS_Level CHECK (ProficiencyLevel IN ('Beginner','Intermediate','Advanced','Expert')),
    YearsExperience  TINYINT NOT NULL CONSTRAINT DF_FS_Years DEFAULT 0,
    CONSTRAINT PK_FreelancerSkill PRIMARY KEY (FreelancerID, SkillID)
);

-- Catalogue of AI services the platform supports
CREATE TABLE AIService (
    ServiceID   INT IDENTITY(1,1) CONSTRAINT PK_AIService PRIMARY KEY,
    CategoryID  INT NOT NULL CONSTRAINT FK_AIService_Category REFERENCES SkillCategory(CategoryID),
    ServiceName NVARCHAR(100) NOT NULL CONSTRAINT UQ_AIService_Name UNIQUE,
    Description NVARCHAR(300) NULL,
    BaseRate    DECIMAL(10,2) NOT NULL CONSTRAINT CK_AIService_Rate CHECK (BaseRate > 0),
    IsActive    BIT NOT NULL CONSTRAINT DF_AIService_Active DEFAULT 1
);

-- M:N  Freelancer <-> AIService (each freelancer sets own price)
CREATE TABLE FreelancerService (
    FreelancerID INT NOT NULL CONSTRAINT FK_FSvc_Freelancer REFERENCES Freelancer(FreelancerID) ON DELETE CASCADE,
    ServiceID    INT NOT NULL CONSTRAINT FK_FSvc_Service REFERENCES AIService(ServiceID),
    Price        DECIMAL(10,2) NOT NULL CONSTRAINT CK_FSvc_Price CHECK (Price > 0),
    DeliveryDays SMALLINT NOT NULL CONSTRAINT CK_FSvc_Days CHECK (DeliveryDays > 0),
    CONSTRAINT PK_FreelancerService PRIMARY KEY (FreelancerID, ServiceID)
);

-- ------------------------------------------------------------- Projects ----
CREATE TABLE Project (
    ProjectID   INT IDENTITY(1,1) CONSTRAINT PK_Project PRIMARY KEY,
    ClientID    INT NOT NULL CONSTRAINT FK_Project_Client REFERENCES Client(ClientID),
    CategoryID  INT NOT NULL CONSTRAINT FK_Project_Category REFERENCES SkillCategory(CategoryID),
    Title       NVARCHAR(150) NOT NULL,
    Description NVARCHAR(1000) NOT NULL,
    Budget      DECIMAL(12,2) NOT NULL CONSTRAINT CK_Project_Budget CHECK (Budget > 0),
    Deadline    DATE NOT NULL,
    Status      VARCHAR(12) NOT NULL CONSTRAINT DF_Project_Status DEFAULT 'Open'
                CONSTRAINT CK_Project_Status CHECK (Status IN ('Open','In Progress','Completed','Cancelled')),
    PostedAt    DATETIME2 NOT NULL CONSTRAINT DF_Project_Posted DEFAULT SYSDATETIME()
);

-- Skills a project requires
CREATE TABLE ProjectRequirement (
    RequirementID INT IDENTITY(1,1) CONSTRAINT PK_ProjectRequirement PRIMARY KEY,
    ProjectID     INT NOT NULL CONSTRAINT FK_PReq_Project REFERENCES Project(ProjectID) ON DELETE CASCADE,
    SkillID       INT NOT NULL CONSTRAINT FK_PReq_Skill REFERENCES AISkill(SkillID),
    Importance    VARCHAR(10) NOT NULL CONSTRAINT DF_PReq_Imp DEFAULT 'Required'
                  CONSTRAINT CK_PReq_Imp CHECK (Importance IN ('Required','Preferred')),
    CONSTRAINT UQ_PReq UNIQUE (ProjectID, SkillID)
);

CREATE TABLE Proposal (
    ProposalID   INT IDENTITY(1,1) CONSTRAINT PK_Proposal PRIMARY KEY,
    ProjectID    INT NOT NULL CONSTRAINT FK_Proposal_Project REFERENCES Project(ProjectID),
    FreelancerID INT NOT NULL CONSTRAINT FK_Proposal_Freelancer REFERENCES Freelancer(FreelancerID),
    BidAmount    DECIMAL(12,2) NOT NULL CONSTRAINT CK_Proposal_Bid CHECK (BidAmount > 0),
    DeliveryDays SMALLINT NOT NULL CONSTRAINT CK_Proposal_Days CHECK (DeliveryDays > 0),
    CoverLetter  NVARCHAR(1000) NOT NULL,
    Status       VARCHAR(10) NOT NULL CONSTRAINT DF_Proposal_Status DEFAULT 'Pending'
                 CONSTRAINT CK_Proposal_Status CHECK (Status IN ('Pending','Accepted','Rejected','Withdrawn')),
    SubmittedAt  DATETIME2 NOT NULL CONSTRAINT DF_Proposal_Submitted DEFAULT SYSDATETIME(),
    CONSTRAINT UQ_Proposal UNIQUE (ProjectID, FreelancerID)   -- one proposal per freelancer per project
);

-- One assignment per project (the selected freelancer)
CREATE TABLE Assignment (
    AssignmentID INT IDENTITY(1,1) CONSTRAINT PK_Assignment PRIMARY KEY,
    ProjectID    INT NOT NULL CONSTRAINT UQ_Assignment_Project UNIQUE
                 CONSTRAINT FK_Assignment_Project REFERENCES Project(ProjectID),
    FreelancerID INT NOT NULL CONSTRAINT FK_Assignment_Freelancer REFERENCES Freelancer(FreelancerID),
    ProposalID   INT NOT NULL CONSTRAINT UQ_Assignment_Proposal UNIQUE
                 CONSTRAINT FK_Assignment_Proposal REFERENCES Proposal(ProposalID),
    AgreedAmount DECIMAL(12,2) NOT NULL CONSTRAINT CK_Assignment_Amount CHECK (AgreedAmount > 0),
    StartDate    DATE NOT NULL,
    EndDate      DATE NULL,
    Status       VARCHAR(10) NOT NULL CONSTRAINT DF_Assignment_Status DEFAULT 'Active'
                 CONSTRAINT CK_Assignment_Status CHECK (Status IN ('Active','Completed','Terminated')),
    CONSTRAINT CK_Assignment_Dates CHECK (EndDate IS NULL OR EndDate >= StartDate)
);

CREATE TABLE Payment (
    PaymentID    INT IDENTITY(1,1) CONSTRAINT PK_Payment PRIMARY KEY,
    AssignmentID INT NOT NULL CONSTRAINT FK_Payment_Assignment REFERENCES Assignment(AssignmentID),
    Amount       DECIMAL(12,2) NOT NULL CONSTRAINT CK_Payment_Amount CHECK (Amount > 0),
    PlatformFee  DECIMAL(12,2) NOT NULL CONSTRAINT DF_Payment_Fee DEFAULT 0,
    Method       VARCHAR(15) NOT NULL CONSTRAINT CK_Payment_Method CHECK (Method IN ('Credit Card','Bank Transfer','PayPal')),
    Status       VARCHAR(10) NOT NULL CONSTRAINT DF_Payment_Status DEFAULT 'Pending'
                 CONSTRAINT CK_Payment_Status CHECK (Status IN ('Pending','Completed','Failed','Refunded')),
    PaymentDate  DATETIME2 NOT NULL CONSTRAINT DF_Payment_Date DEFAULT SYSDATETIME()
);

-- Client rates freelancer and freelancer rates client (max one each per assignment)
CREATE TABLE Review (
    ReviewID     INT IDENTITY(1,1) CONSTRAINT PK_Review PRIMARY KEY,
    AssignmentID INT NOT NULL CONSTRAINT FK_Review_Assignment REFERENCES Assignment(AssignmentID),
    ReviewerRole VARCHAR(10) NOT NULL CONSTRAINT CK_Review_Role CHECK (ReviewerRole IN ('Client','Freelancer')),
    Rating       TINYINT NOT NULL CONSTRAINT CK_Review_Rating CHECK (Rating BETWEEN 1 AND 5),
    Comment      NVARCHAR(500) NULL,
    CreatedAt    DATETIME2 NOT NULL CONSTRAINT DF_Review_Created DEFAULT SYSDATETIME(),
    CONSTRAINT UQ_Review UNIQUE (AssignmentID, ReviewerRole)
);

-- Complaints / disputes handled by administrators
CREATE TABLE Dispute (
    DisputeID      INT IDENTITY(1,1) CONSTRAINT PK_Dispute PRIMARY KEY,
    ProjectID      INT NOT NULL CONSTRAINT FK_Dispute_Project REFERENCES Project(ProjectID),
    RaisedByUserID INT NOT NULL CONSTRAINT FK_Dispute_User REFERENCES Users(UserID),
    Subject        NVARCHAR(120) NOT NULL,
    Description    NVARCHAR(600) NOT NULL,
    Status         VARCHAR(12) NOT NULL CONSTRAINT DF_Dispute_Status DEFAULT 'Open'
                   CONSTRAINT CK_Dispute_Status CHECK (Status IN ('Open','Under Review','Resolved','Closed')),
    Resolution     NVARCHAR(500) NULL,
    CreatedAt      DATETIME2 NOT NULL CONSTRAINT DF_Dispute_Created DEFAULT SYSDATETIME()
);
GO

-- Indexes on foreign keys used for frequent joins / filters
CREATE INDEX IX_Project_Client      ON Project(ClientID);
CREATE INDEX IX_Project_Status      ON Project(Status);
CREATE INDEX IX_Proposal_Project    ON Proposal(ProjectID);
CREATE INDEX IX_Proposal_Freelancer ON Proposal(FreelancerID);
CREATE INDEX IX_Payment_Assignment  ON Payment(AssignmentID);
CREATE INDEX IX_FS_Skill            ON FreelancerSkill(SkillID);
GO
