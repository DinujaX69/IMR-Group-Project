/* ============================================================================
   File 3 of 3 : Programmability - UDFs, Views, Triggers, Stored Procedures
   Run AFTER 01_schema.sql and 02_sample_data.sql
   ============================================================================ */
USE AIFreelanceDB;
GO

/* ============================ USER DEFINED FUNCTIONS ==================== */

-- UDF 1: platform commission (default 10%) charged on a payment amount
CREATE OR ALTER FUNCTION dbo.fn_PlatformFee (@Amount DECIMAL(12,2))
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN CAST(ISNULL(@Amount, 0) * 0.10 AS DECIMAL(12,2));
END;
GO

-- UDF 2: average rating a freelancer received from clients (NULL if none)
CREATE OR ALTER FUNCTION dbo.fn_FreelancerRating (@FreelancerID INT)
RETURNS DECIMAL(3,2)
AS
BEGIN
    RETURN (SELECT CAST(AVG(CAST(r.Rating AS DECIMAL(4,2))) AS DECIMAL(3,2))
            FROM Review r
            JOIN Assignment a ON a.AssignmentID = r.AssignmentID
            WHERE a.FreelancerID = @FreelancerID AND r.ReviewerRole = 'Client');
END;
GO

-- UDF 3: average rating a client received from freelancers
CREATE OR ALTER FUNCTION dbo.fn_ClientRating (@ClientID INT)
RETURNS DECIMAL(3,2)
AS
BEGIN
    RETURN (SELECT CAST(AVG(CAST(r.Rating AS DECIMAL(4,2))) AS DECIMAL(3,2))
            FROM Review r
            JOIN Assignment a ON a.AssignmentID = r.AssignmentID
            JOIN Project p    ON p.ProjectID = a.ProjectID
            WHERE p.ClientID = @ClientID AND r.ReviewerRole = 'Freelancer');
END;
GO

-- UDF 4: amount still unpaid on an assignment (only Completed payments count)
CREATE OR ALTER FUNCTION dbo.fn_OutstandingAmount (@AssignmentID INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @Agreed DECIMAL(12,2), @Paid DECIMAL(12,2);
    SELECT @Agreed = AgreedAmount FROM Assignment WHERE AssignmentID = @AssignmentID;
    SELECT @Paid = ISNULL(SUM(Amount), 0) FROM Payment WHERE AssignmentID = @AssignmentID AND Status = 'Completed';
    RETURN ISNULL(@Agreed, 0) - @Paid;
END;
GO

/* ================================== VIEWS =============================== */

-- View 1: freelancer summary (skills, projects, earnings, rating)
CREATE OR ALTER VIEW dbo.vw_FreelancerSummary AS
SELECT f.FreelancerID, f.FullName, f.Country, f.HourlyRate, f.ExperienceYears,
       (SELECT COUNT(*) FROM FreelancerSkill fs WHERE fs.FreelancerID = f.FreelancerID)                       AS SkillCount,
       (SELECT COUNT(*) FROM Assignment a WHERE a.FreelancerID = f.FreelancerID)                              AS TotalProjects,
       (SELECT COUNT(*) FROM Assignment a WHERE a.FreelancerID = f.FreelancerID AND a.Status = 'Completed')   AS CompletedProjects,
       ISNULL((SELECT SUM(p.Amount - p.PlatformFee) FROM Payment p JOIN Assignment a ON a.AssignmentID = p.AssignmentID
               WHERE a.FreelancerID = f.FreelancerID AND p.Status = 'Completed'), 0)                          AS NetEarnings,
       dbo.fn_FreelancerRating(f.FreelancerID)                                                                AS AvgRating
FROM Freelancer f;
GO

-- View 2: client summary (projects posted, spend, rating)
CREATE OR ALTER VIEW dbo.vw_ClientSummary AS
SELECT c.ClientID, c.OrganizationName, c.Country, c.Industry,
       COUNT(p.ProjectID)                                         AS ProjectsPosted,
       SUM(CASE WHEN p.Status = 'Open' THEN 1 ELSE 0 END)         AS OpenProjects,
       SUM(CASE WHEN p.Status = 'Completed' THEN 1 ELSE 0 END)    AS CompletedProjects,
       ISNULL(SUM(p.Budget), 0)                                   AS TotalBudget,
       ISNULL((SELECT SUM(pay.Amount) FROM Payment pay JOIN Assignment a ON a.AssignmentID = pay.AssignmentID
               JOIN Project pp ON pp.ProjectID = a.ProjectID
               WHERE pp.ClientID = c.ClientID AND pay.Status = 'Completed'), 0) AS TotalPaid,
       dbo.fn_ClientRating(c.ClientID)                            AS AvgRating
FROM Client c LEFT JOIN Project p ON p.ClientID = c.ClientID
GROUP BY c.ClientID, c.OrganizationName, c.Country, c.Industry;
GO

-- View 3: payment summary for every assignment
CREATE OR ALTER VIEW dbo.vw_ProjectPaymentSummary AS
SELECT a.AssignmentID, p.ProjectID, p.Title, c.OrganizationName AS Client, f.FullName AS Freelancer,
       a.AgreedAmount,
       ISNULL(SUM(CASE WHEN pay.Status = 'Completed' THEN pay.Amount END), 0)      AS AmountPaid,
       dbo.fn_OutstandingAmount(a.AssignmentID)                                    AS Outstanding,
       ISNULL(SUM(CASE WHEN pay.Status = 'Completed' THEN pay.PlatformFee END), 0) AS PlatformFees,
       a.Status AS AssignmentStatus, p.Status AS ProjectStatus
FROM Assignment a
JOIN Project p    ON p.ProjectID = a.ProjectID
JOIN Client c     ON c.ClientID = p.ClientID
JOIN Freelancer f ON f.FreelancerID = a.FreelancerID
LEFT JOIN Payment pay ON pay.AssignmentID = a.AssignmentID
GROUP BY a.AssignmentID, p.ProjectID, p.Title, c.OrganizationName, f.FullName, a.AgreedAmount, a.Status, p.Status;
GO

-- View 4: AI service/category report (demand vs supply)
CREATE OR ALTER VIEW dbo.vw_ServiceReport AS
SELECT s.ServiceID, s.ServiceName, sc.CategoryName, s.BaseRate,
       COUNT(fs.FreelancerID)  AS FreelancersOffering,
       AVG(fs.Price)           AS AvgPrice,
       (SELECT COUNT(*) FROM Project p WHERE p.CategoryID = s.CategoryID) AS ProjectsInCategory
FROM AIService s
JOIN SkillCategory sc ON sc.CategoryID = s.CategoryID
LEFT JOIN FreelancerService fs ON fs.ServiceID = s.ServiceID
GROUP BY s.ServiceID, s.ServiceName, sc.CategoryName, s.BaseRate, s.CategoryID;
GO

-- View 5: open projects with proposal counts and required skills
CREATE OR ALTER VIEW dbo.vw_OpenProjects AS
SELECT p.ProjectID, p.Title, p.Description, p.Budget, p.Deadline, p.PostedAt,
       sc.CategoryName, c.OrganizationName AS Client,
       (SELECT COUNT(*) FROM Proposal pr WHERE pr.ProjectID = p.ProjectID) AS ProposalCount,
       (SELECT STRING_AGG(s.SkillName, ', ') FROM ProjectRequirement r JOIN AISkill s ON s.SkillID = r.SkillID
        WHERE r.ProjectID = p.ProjectID) AS RequiredSkills
FROM Project p
JOIN SkillCategory sc ON sc.CategoryID = p.CategoryID
JOIN Client c ON c.ClientID = p.ClientID
WHERE p.Status = 'Open';
GO

/* ================================ TRIGGERS ============================== */

-- Trigger 1: when a freelancer is assigned, move the project to 'In Progress',
-- accept the chosen proposal and reject all other pending proposals.
CREATE OR ALTER TRIGGER dbo.trg_Assignment_AfterInsert ON Assignment
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE p SET Status = 'In Progress'
    FROM Project p JOIN inserted i ON i.ProjectID = p.ProjectID;

    UPDATE pr SET Status = 'Accepted'
    FROM Proposal pr JOIN inserted i ON i.ProposalID = pr.ProposalID;

    UPDATE pr SET Status = 'Rejected'
    FROM Proposal pr JOIN inserted i ON i.ProjectID = pr.ProjectID
    WHERE pr.ProposalID <> i.ProposalID AND pr.Status = 'Pending';
END;
GO

-- Trigger 2: after a payment is recorded/updated, if completed payments cover the
-- agreed amount, close the assignment and mark the project 'Completed'.
CREATE OR ALTER TRIGGER dbo.trg_Payment_AfterWrite ON Payment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE a SET Status = 'Completed', EndDate = ISNULL(a.EndDate, CAST(SYSDATETIME() AS DATE))
    FROM Assignment a
    WHERE a.AssignmentID IN (SELECT AssignmentID FROM inserted)
      AND a.Status = 'Active'
      AND dbo.fn_OutstandingAmount(a.AssignmentID) <= 0;

    UPDATE p SET Status = 'Completed'
    FROM Project p JOIN Assignment a ON a.ProjectID = p.ProjectID
    WHERE a.AssignmentID IN (SELECT AssignmentID FROM inserted)
      AND a.Status = 'Completed' AND p.Status = 'In Progress';
END;
GO

-- Trigger 3: reviews are only allowed once the assignment is Completed
CREATE OR ALTER TRIGGER dbo.trg_Review_Validate ON Review
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN Assignment a ON a.AssignmentID = i.AssignmentID WHERE a.Status <> 'Completed')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50010, 'Reviews can only be added after the project is completed.', 1;
    END;
END;
GO

/* ============================ STORED PROCEDURES ========================= */

-- SP 1: register a Client or Freelancer (user account + profile in one transaction)
CREATE OR ALTER PROCEDURE dbo.sp_RegisterUser
    @Email NVARCHAR(150), @PasswordHash VARCHAR(300), @Role VARCHAR(12),
    @FullName NVARCHAR(100), @Organization NVARCHAR(120) = NULL, @Country NVARCHAR(60),
    @NewUserID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Role NOT IN ('Client','Freelancer') THROW 50001, 'Only Client or Freelancer accounts can self-register.', 1;
    IF EXISTS (SELECT 1 FROM Users WHERE Email = @Email) THROW 50002, 'This email is already registered.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Users (Email, PasswordHash, Role) VALUES (@Email, @PasswordHash, @Role);
        SET @NewUserID = SCOPE_IDENTITY();
        IF @Role = 'Freelancer'
            INSERT INTO Freelancer (UserID, FullName, Country, HourlyRate) VALUES (@NewUserID, @FullName, @Country, 25);
        ELSE
            INSERT INTO Client (UserID, OrganizationName, ContactName, Country)
            VALUES (@NewUserID, ISNULL(NULLIF(@Organization, ''), @FullName), @FullName, @Country);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- SP 2: post a project with its required skills (comma separated SkillIDs)
CREATE OR ALTER PROCEDURE dbo.sp_PostProject
    @ClientID INT, @CategoryID INT, @Title NVARCHAR(150), @Description NVARCHAR(1000),
    @Budget DECIMAL(12,2), @Deadline DATE, @SkillIDs VARCHAR(200) = NULL, @NewProjectID INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Budget <= 0 THROW 50003, 'Budget must be greater than zero.', 1;
    IF @Deadline <= CAST(SYSDATETIME() AS DATE) THROW 50004, 'Deadline must be in the future.', 1;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO Project (ClientID, CategoryID, Title, Description, Budget, Deadline)
        VALUES (@ClientID, @CategoryID, @Title, @Description, @Budget, @Deadline);
        SET @NewProjectID = SCOPE_IDENTITY();
        INSERT INTO ProjectRequirement (ProjectID, SkillID)
        SELECT DISTINCT @NewProjectID, CAST(value AS INT)
        FROM STRING_SPLIT(ISNULL(@SkillIDs, ''), ',') WHERE TRY_CAST(value AS INT) IS NOT NULL;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- SP 3: freelancer submits a proposal (validates project is open, no duplicates)
CREATE OR ALTER PROCEDURE dbo.sp_SubmitProposal
    @ProjectID INT, @FreelancerID INT, @BidAmount DECIMAL(12,2), @DeliveryDays SMALLINT, @CoverLetter NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Project WHERE ProjectID = @ProjectID AND Status = 'Open')
        THROW 50005, 'This project is not open for proposals.', 1;
    IF EXISTS (SELECT 1 FROM Proposal WHERE ProjectID = @ProjectID AND FreelancerID = @FreelancerID)
        THROW 50006, 'You have already submitted a proposal for this project.', 1;
    INSERT INTO Proposal (ProjectID, FreelancerID, BidAmount, DeliveryDays, CoverLetter)
    VALUES (@ProjectID, @FreelancerID, @BidAmount, @DeliveryDays, @CoverLetter);
END;
GO

-- SP 4: client selects a freelancer. Creates the assignment; trigger updates statuses.
CREATE OR ALTER PROCEDURE dbo.sp_AcceptProposal @ProposalID INT, @ClientID INT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ProjectID INT, @FreelancerID INT, @Bid DECIMAL(12,2), @Days SMALLINT;
    SELECT @ProjectID = pr.ProjectID, @FreelancerID = pr.FreelancerID, @Bid = pr.BidAmount, @Days = pr.DeliveryDays
    FROM Proposal pr JOIN Project p ON p.ProjectID = pr.ProjectID
    WHERE pr.ProposalID = @ProposalID AND p.ClientID = @ClientID AND p.Status = 'Open' AND pr.Status = 'Pending';
    IF @ProjectID IS NULL THROW 50007, 'Proposal not found, not pending, or project is no longer open.', 1;
    INSERT INTO Assignment (ProjectID, FreelancerID, ProposalID, AgreedAmount, StartDate)
    VALUES (@ProjectID, @FreelancerID, @ProposalID, @Bid, CAST(SYSDATETIME() AS DATE));
END;
GO

-- SP 5: client records a payment (fee computed by UDF; cannot exceed outstanding)
CREATE OR ALTER PROCEDURE dbo.sp_RecordPayment
    @AssignmentID INT, @ClientID INT, @Amount DECIMAL(12,2), @Method VARCHAR(15)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Assignment a JOIN Project p ON p.ProjectID = a.ProjectID
                   WHERE a.AssignmentID = @AssignmentID AND p.ClientID = @ClientID AND a.Status = 'Active')
        THROW 50008, 'Active assignment not found for this client.', 1;
    IF @Amount <= 0 OR @Amount > dbo.fn_OutstandingAmount(@AssignmentID)
        THROW 50009, 'Payment must be greater than zero and not exceed the outstanding amount.', 1;
    INSERT INTO Payment (AssignmentID, Amount, PlatformFee, Method, Status)
    VALUES (@AssignmentID, @Amount, dbo.fn_PlatformFee(@Amount), @Method, 'Completed');
END;
GO

-- SP 6: find freelancers matching a list of skills (comma separated SkillIDs)
CREATE OR ALTER PROCEDURE dbo.sp_FindFreelancersBySkill @SkillIDs VARCHAR(200), @MinRating DECIMAL(3,2) = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Needed INT = (SELECT COUNT(DISTINCT TRY_CAST(value AS INT)) FROM STRING_SPLIT(@SkillIDs, ',') WHERE TRY_CAST(value AS INT) IS NOT NULL);
    SELECT f.FreelancerID, f.FullName, f.Country, f.HourlyRate, COUNT(*) AS MatchedSkills, @Needed AS SkillsRequested,
           dbo.fn_FreelancerRating(f.FreelancerID) AS AvgRating,
           STRING_AGG(s.SkillName + ' (' + fs.ProficiencyLevel + ')', ', ') AS MatchingSkills
    FROM FreelancerSkill fs
    JOIN Freelancer f ON f.FreelancerID = fs.FreelancerID
    JOIN AISkill s ON s.SkillID = fs.SkillID
    WHERE fs.SkillID IN (SELECT TRY_CAST(value AS INT) FROM STRING_SPLIT(@SkillIDs, ','))
    GROUP BY f.FreelancerID, f.FullName, f.Country, f.HourlyRate
    HAVING ISNULL(dbo.fn_FreelancerRating(f.FreelancerID), 0) >= @MinRating
    ORDER BY COUNT(*) DESC, dbo.fn_FreelancerRating(f.FreelancerID) DESC;
END;
GO

-- SP 7: monthly revenue report (gross volume, platform fees, payment count)
CREATE OR ALTER PROCEDURE dbo.sp_RevenueReport @FromDate DATE = NULL, @ToDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT FORMAT(PaymentDate, 'yyyy-MM') AS [Month], COUNT(*) AS Payments,
           SUM(Amount) AS GrossVolume, SUM(PlatformFee) AS PlatformRevenue, SUM(Amount - PlatformFee) AS PaidToFreelancers
    FROM Payment
    WHERE Status = 'Completed'
      AND (@FromDate IS NULL OR PaymentDate >= @FromDate) AND (@ToDate IS NULL OR PaymentDate < DATEADD(DAY, 1, @ToDate))
    GROUP BY FORMAT(PaymentDate, 'yyyy-MM')
    ORDER BY [Month];
END;
GO

-- SP 8: detailed report for one freelancer (profile + project history)
CREATE OR ALTER PROCEDURE dbo.sp_FreelancerReport @FreelancerID INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_FreelancerSummary WHERE FreelancerID = @FreelancerID;
    SELECT p.Title, c.OrganizationName AS Client, a.AgreedAmount, a.Status, a.StartDate, a.EndDate,
           dbo.fn_OutstandingAmount(a.AssignmentID) AS Outstanding
    FROM Assignment a JOIN Project p ON p.ProjectID = a.ProjectID JOIN Client c ON c.ClientID = p.ClientID
    WHERE a.FreelancerID = @FreelancerID ORDER BY a.StartDate DESC;
END;
GO
