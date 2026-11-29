
IF DB_ID('AIFreelanceDB') IS NULL CREATE DATABASE AIFreelanceDB;
GO
USE AIFreelanceDB;
GO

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

