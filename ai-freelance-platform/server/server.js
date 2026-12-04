/**
 * AI Projects & Services Freelancing Platform - REST API
 * Node.js + Express + SQL Server (mssql). All business rules live in the database
 * (constraints, triggers, UDFs, stored procedures); this layer handles auth + routing.
 */
const express = require('express');
const sql = require('mssql/msnodesqlv8');
const crypto = require('crypto');
const path = require('path');
const config = require('./config');

const app = express();
app.use(express.json());
app.use(express.static(path.join(__dirname, '..', 'public')));

let pool;
const getPool = async () => pool || (pool = await new sql.ConnectionPool(config.db).connect());

/** Run a parameterised query. params = { name: value }. Parameterisation prevents SQL injection. */
async function run(text, params = {}) {
  const req = (await getPool()).request();
  for (const [k, v] of Object.entries(params)) req.input(k, v);
  return (await req.query(text)).recordset;
}
/** Execute a stored procedure; out = { name: sql type } for OUTPUT parameters. */
async function exec(name, params = {}, out = {}) {
  const req = (await getPool()).request();
  for (const [k, v] of Object.entries(params)) req.input(k, v);
  for (const [k, t] of Object.entries(out)) req.output(k, t);
  return req.execute(name);
}
const wrap = (fn) => (req, res) => fn(req, res).catch((e) => {
  console.error('FULL ERROR DETAILS:');
console.dir(e, { depth: 10 });
  res.status(400).json({ error: e.message });
});

// ----------------------------------------------------------- authentication --
function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  return salt.toString('hex') + ':' + crypto.scryptSync(password, salt, 64).toString('hex');
}
function verifyPassword(password, stored) {
  const [saltHex, hashHex] = stored.split(':');
  const test = crypto.scryptSync(password, Buffer.from(saltHex, 'hex'), 64);
  return crypto.timingSafeEqual(test, Buffer.from(hashHex, 'hex'));
}
const sessions = new Map(); // token -> { userId, role, profileId, name }

/** Middleware: require a valid token and (optionally) one of the given roles. */
const auth = (...roles) => (req, res, next) => {
  const s = sessions.get((req.headers.authorization || '').replace('Bearer ', ''));
  if (!s) return res.status(401).json({ error: 'Please sign in.' });
  if (roles.length && !roles.includes(s.role)) return res.status(403).json({ error: 'You do not have access to this.' });
  req.user = s;
  next();
};

app.post('/api/auth/login', wrap(async (req, res) => {
  const { email, password } = req.body;
  const [u] = await run('SELECT UserID, PasswordHash, Role, IsActive FROM Users WHERE Email = @e', { e: email || '' });
  if (!u || !verifyPassword(password || '', u.PasswordHash)) return res.status(401).json({ error: 'Incorrect email or password.' });
  if (!u.IsActive) return res.status(403).json({ error: 'This account has been deactivated.' });
  let profileId = null, name = u.Role;
  if (u.Role === 'Freelancer') [{ FreelancerID: profileId, FullName: name }] = await run('SELECT FreelancerID, FullName FROM Freelancer WHERE UserID=@u', { u: u.UserID });
  if (u.Role === 'Client') [{ ClientID: profileId, OrganizationName: name }] = await run('SELECT ClientID, OrganizationName FROM Client WHERE UserID=@u', { u: u.UserID });
  const token = crypto.randomBytes(24).toString('hex');
  sessions.set(token, { userId: u.UserID, role: u.Role, profileId, name });
  res.json({ token, user: { role: u.Role, name, email } });
}));

app.post('/api/auth/register', wrap(async (req, res) => {
  const { email, password, role, fullName, organization, country } = req.body;
  if (!password || password.length < 8) throw new Error('Password must be at least 8 characters.');
  await exec('sp_RegisterUser', { Email: email, PasswordHash: hashPassword(password), Role: role, FullName: fullName,
    Organization: organization || null, Country: country }, { NewUserID: sql.Int });
  res.json({ ok: true });
}));

app.post('/api/auth/logout', auth(), (req, res) => {
  sessions.delete((req.headers.authorization || '').replace('Bearer ', ''));
  res.json({ ok: true });
});

// --------------------------------------------------------------- lookups -----
app.get('/api/lookups', auth(), wrap(async (req, res) => {
  res.json({
    categories: await run('SELECT CategoryID, CategoryName FROM SkillCategory ORDER BY CategoryName'),
    skills: await run('SELECT s.SkillID, s.SkillName, s.CategoryID, c.CategoryName FROM AISkill s JOIN SkillCategory c ON c.CategoryID=s.CategoryID ORDER BY s.SkillName'),
    services: await run('SELECT ServiceID, ServiceName, CategoryID, BaseRate, IsActive FROM AIService ORDER BY ServiceName'),
  });
}));

// ------------------------------------------------------------ freelancer -----
const F = auth('Freelancer');
app.get('/api/freelancer/me', F, wrap(async (req, res) => {
  const id = req.user.profileId;
  const [profile] = await run('SELECT *, dbo.fn_FreelancerRating(FreelancerID) AS AvgRating FROM Freelancer WHERE FreelancerID=@id', { id });
  res.json({
    profile,
    skills: await run('SELECT s.SkillID, s.SkillName, fs.ProficiencyLevel, fs.YearsExperience FROM FreelancerSkill fs JOIN AISkill s ON s.SkillID=fs.SkillID WHERE fs.FreelancerID=@id', { id }),
    services: await run('SELECT a.ServiceID, a.ServiceName, fs.Price, fs.DeliveryDays FROM FreelancerService fs JOIN AIService a ON a.ServiceID=fs.ServiceID WHERE fs.FreelancerID=@id', { id }),
  });
}));
app.put('/api/freelancer/me', F, wrap(async (req, res) => {
  const b = req.body;
  await run('UPDATE Freelancer SET FullName=@n, Country=@c, HourlyRate=@r, ExperienceYears=@x, Bio=@b WHERE FreelancerID=@id',
    { n: b.fullName, c: b.country, r: Number(b.hourlyRate), x: Number(b.experienceYears), b: b.bio, id: req.user.profileId });
  res.json({ ok: true });
}));
app.put('/api/freelancer/skills', F, wrap(async (req, res) => {
  const b = req.body;
  await run(`MERGE FreelancerSkill AS t USING (SELECT @f AS F, @s AS S) AS x ON t.FreelancerID=x.F AND t.SkillID=x.S
             WHEN MATCHED THEN UPDATE SET ProficiencyLevel=@l, YearsExperience=@y
             WHEN NOT MATCHED THEN INSERT (FreelancerID, SkillID, ProficiencyLevel, YearsExperience) VALUES (@f, @s, @l, @y);`,
    { f: req.user.profileId, s: Number(b.skillId), l: b.level, y: Number(b.years) });
  res.json({ ok: true });
}));
app.delete('/api/freelancer/skills/:id', F, wrap(async (req, res) => {
  await run('DELETE FROM FreelancerSkill WHERE FreelancerID=@f AND SkillID=@s', { f: req.user.profileId, s: Number(req.params.id) });
  res.json({ ok: true });
}));
app.put('/api/freelancer/services', F, wrap(async (req, res) => {
  const b = req.body;
  await run(`MERGE FreelancerService AS t USING (SELECT @f AS F, @s AS S) AS x ON t.FreelancerID=x.F AND t.ServiceID=x.S
             WHEN MATCHED THEN UPDATE SET Price=@p, DeliveryDays=@d
             WHEN NOT MATCHED THEN INSERT (FreelancerID, ServiceID, Price, DeliveryDays) VALUES (@f, @s, @p, @d);`,
    { f: req.user.profileId, s: Number(b.serviceId), p: Number(b.price), d: Number(b.days) });
  res.json({ ok: true });
}));
app.delete('/api/freelancer/services/:id', F, wrap(async (req, res) => {
  await run('DELETE FROM FreelancerService WHERE FreelancerID=@f AND ServiceID=@s', { f: req.user.profileId, s: Number(req.params.id) });
  res.json({ ok: true });
}));

app.get('/api/projects/open', auth('Freelancer'), wrap(async (req, res) => {
  res.json(await run(`SELECT v.*, (SELECT COUNT(*) FROM Proposal WHERE ProjectID=v.ProjectID AND FreelancerID=@f) AS AlreadyProposed
                      FROM vw_OpenProjects v ORDER BY v.PostedAt DESC`, { f: req.user.profileId }));
}));
app.post('/api/proposals', F, wrap(async (req, res) => {
  const b = req.body;
  await exec('sp_SubmitProposal', { ProjectID: Number(b.projectId), FreelancerID: req.user.profileId,
    BidAmount: Number(b.bid), DeliveryDays: Number(b.days), CoverLetter: b.cover });
  res.json({ ok: true });
}));
app.get('/api/freelancer/proposals', F, wrap(async (req, res) => {
  res.json(await run(`SELECT pr.ProposalID, p.Title, c.OrganizationName AS Client, pr.BidAmount, pr.DeliveryDays, pr.Status, pr.SubmittedAt
                      FROM Proposal pr JOIN Project p ON p.ProjectID=pr.ProjectID JOIN Client c ON c.ClientID=p.ClientID
                      WHERE pr.FreelancerID=@f ORDER BY pr.SubmittedAt DESC`, { f: req.user.profileId }));
}));
app.post('/api/proposals/:id/withdraw', F, wrap(async (req, res) => {
  await run("UPDATE Proposal SET Status='Withdrawn' WHERE ProposalID=@id AND FreelancerID=@f AND Status='Pending'", { id: Number(req.params.id), f: req.user.profileId });
  res.json({ ok: true });
}));

// ---------------------------------------------------------------- client -----
const C = auth('Client');
app.get('/api/client/me', C, wrap(async (req, res) => {
  const [profile] = await run('SELECT *, dbo.fn_ClientRating(ClientID) AS AvgRating FROM Client WHERE ClientID=@id', { id: req.user.profileId });
  res.json({ profile });
}));
app.put('/api/client/me', C, wrap(async (req, res) => {
  const b = req.body;
  await run('UPDATE Client SET OrganizationName=@o, ContactName=@n, Country=@c, Industry=@i WHERE ClientID=@id',
    { o: b.organizationName, n: b.contactName, c: b.country, i: b.industry, id: req.user.profileId });
  res.json({ ok: true });
}));
app.post('/api/projects', C, wrap(async (req, res) => {
  const b = req.body;
  const r = await exec('sp_PostProject', { ClientID: req.user.profileId, CategoryID: Number(b.categoryId), Title: b.title,
    Description: b.description, Budget: Number(b.budget), Deadline: b.deadline, SkillIDs: (b.skillIds || []).join(',') }, { NewProjectID: sql.Int });
  res.json({ projectId: r.output.NewProjectID });
}));
app.get('/api/client/projects', C, wrap(async (req, res) => {
  res.json(await run(`SELECT p.ProjectID, p.Title, p.Budget, p.Deadline, p.Status, sc.CategoryName,
                             (SELECT COUNT(*) FROM Proposal WHERE ProjectID=p.ProjectID) AS ProposalCount,
                             (SELECT STRING_AGG(s.SkillName, ', ') FROM ProjectRequirement r JOIN AISkill s ON s.SkillID=r.SkillID WHERE r.ProjectID=p.ProjectID) AS RequiredSkills
                      FROM Project p JOIN SkillCategory sc ON sc.CategoryID=p.CategoryID WHERE p.ClientID=@c ORDER BY p.PostedAt DESC`, { c: req.user.profileId }));
}));
app.post('/api/projects/:id/cancel', C, wrap(async (req, res) => {
  await run("UPDATE Project SET Status='Cancelled' WHERE ProjectID=@id AND ClientID=@c AND Status='Open'", { id: Number(req.params.id), c: req.user.profileId });
  res.json({ ok: true });
}));
app.get('/api/projects/:id/proposals', C, wrap(async (req, res) => {
  res.json(await run(`SELECT pr.ProposalID, pr.BidAmount, pr.DeliveryDays, pr.CoverLetter, pr.Status, f.FullName, f.Country, f.HourlyRate,
                             dbo.fn_FreelancerRating(f.FreelancerID) AS AvgRating
                      FROM Proposal pr JOIN Freelancer f ON f.FreelancerID=pr.FreelancerID JOIN Project p ON p.ProjectID=pr.ProjectID
                      WHERE pr.ProjectID=@id AND p.ClientID=@c ORDER BY pr.BidAmount`, { id: Number(req.params.id), c: req.user.profileId }));
}));
app.get('/api/projects/:id/matches', C, wrap(async (req, res) => {
  const skills = await run('SELECT r.SkillID FROM ProjectRequirement r JOIN Project p ON p.ProjectID=r.ProjectID WHERE r.ProjectID=@id AND p.ClientID=@c',
    { id: Number(req.params.id), c: req.user.profileId });
  const r = await exec('sp_FindFreelancersBySkill', { SkillIDs: skills.map((s) => s.SkillID).join(',') || '0', MinRating: 0 });
  res.json(r.recordset);
}));
app.post('/api/proposals/:id/accept', C, wrap(async (req, res) => {
  await exec('sp_AcceptProposal', { ProposalID: Number(req.params.id), ClientID: req.user.profileId });
  res.json({ ok: true });
}));
app.post('/api/payments', C, wrap(async (req, res) => {
  const b = req.body;
  await exec('sp_RecordPayment', { AssignmentID: Number(b.assignmentId), ClientID: req.user.profileId, Amount: Number(b.amount), Method: b.method });
  res.json({ ok: true });
}));

// ---- shared: assignments, payments, reviews, disputes (client + freelancer) --
const CF = auth('Client', 'Freelancer');
app.get('/api/assignments', CF, wrap(async (req, res) => {
  const col = req.user.role === 'Client' ? 'p.ClientID' : 'a.FreelancerID';
  res.json(await run(`SELECT v.*, a.StartDate, a.EndDate,
                             (SELECT COUNT(*) FROM Review r WHERE r.AssignmentID=v.AssignmentID AND r.ReviewerRole=@role) AS Reviewed
                      FROM vw_ProjectPaymentSummary v JOIN Assignment a ON a.AssignmentID=v.AssignmentID JOIN Project p ON p.ProjectID=v.ProjectID
                      WHERE ${col}=@id ORDER BY a.StartDate DESC`, { id: req.user.profileId, role: req.user.role }));
}));
app.get('/api/payments', CF, wrap(async (req, res) => {
  const col = req.user.role === 'Client' ? 'p.ClientID' : 'a.FreelancerID';
  res.json(await run(`SELECT pay.PaymentID, p.Title, pay.Amount, pay.PlatformFee, pay.Amount-pay.PlatformFee AS NetAmount, pay.Method, pay.Status, pay.PaymentDate
                      FROM Payment pay JOIN Assignment a ON a.AssignmentID=pay.AssignmentID JOIN Project p ON p.ProjectID=a.ProjectID
                      WHERE ${col}=@id ORDER BY pay.PaymentDate DESC`, { id: req.user.profileId }));
}));
app.post('/api/reviews', CF, wrap(async (req, res) => {
  const b = req.body;
  const col = req.user.role === 'Client' ? 'p.ClientID' : 'a.FreelancerID';
  const ok = await run(`SELECT 1 AS ok FROM Assignment a JOIN Project p ON p.ProjectID=a.ProjectID WHERE a.AssignmentID=@a AND ${col}=@id`,
    { a: Number(b.assignmentId), id: req.user.profileId });
  if (!ok.length) throw new Error('You can only review your own projects.');
  await run('INSERT INTO Review (AssignmentID, ReviewerRole, Rating, Comment) VALUES (@a, @r, @n, @c)',
    { a: Number(b.assignmentId), r: req.user.role, n: Number(b.rating), c: b.comment });
  res.json({ ok: true });
}));
app.get('/api/reviews', CF, wrap(async (req, res) => {
  const col = req.user.role === 'Client' ? 'p.ClientID' : 'a.FreelancerID';
  const other = req.user.role === 'Client' ? 'Freelancer' : 'Client';   // reviews written ABOUT the user
  res.json(await run(`SELECT r.ReviewID, p.Title, r.ReviewerRole, r.Rating, r.Comment, r.CreatedAt
                      FROM Review r JOIN Assignment a ON a.AssignmentID=r.AssignmentID JOIN Project p ON p.ProjectID=a.ProjectID
                      WHERE ${col}=@id AND r.ReviewerRole=@o ORDER BY r.CreatedAt DESC`, { id: req.user.profileId, o: other }));
}));
app.post('/api/disputes', CF, wrap(async (req, res) => {
  const b = req.body;
  await run('INSERT INTO Dispute (ProjectID, RaisedByUserID, Subject, Description) VALUES (@p, @u, @s, @d)',
    { p: Number(b.projectId), u: req.user.userId, s: b.subject, d: b.description });
  res.json({ ok: true });
}));
app.get('/api/disputes/mine', CF, wrap(async (req, res) => {
  res.json(await run(`SELECT d.DisputeID, p.Title, d.Subject, d.Status, d.Resolution, d.CreatedAt FROM Dispute d JOIN Project p ON p.ProjectID=d.ProjectID
                      WHERE d.RaisedByUserID=@u ORDER BY d.CreatedAt DESC`, { u: req.user.userId }));
}));

// ----------------------------------------------------------------- admin -----
const A = auth('Admin');
app.get('/api/admin/users', A, wrap(async (req, res) => {
  res.json(await run(`SELECT u.UserID, u.Email, u.Role, u.IsActive, u.CreatedAt, COALESCE(f.FullName, c.OrganizationName, 'Staff') AS Name
                      FROM Users u LEFT JOIN Freelancer f ON f.UserID=u.UserID LEFT JOIN Client c ON c.UserID=u.UserID ORDER BY u.UserID`));
}));
app.patch('/api/admin/users/:id', A, wrap(async (req, res) => {
  if (Number(req.params.id) === req.user.userId) throw new Error('You cannot deactivate your own account.');
  await run('UPDATE Users SET IsActive=@a WHERE UserID=@id', { a: req.body.isActive ? 1 : 0, id: Number(req.params.id) });
  res.json({ ok: true });
}));
app.post('/api/admin/categories', A, wrap(async (req, res) => {
  await run('INSERT INTO SkillCategory (CategoryName, Description) VALUES (@n, @d)', { n: req.body.name, d: req.body.description });
  res.json({ ok: true });
}));
app.post('/api/admin/skills', A, wrap(async (req, res) => {
  await run('INSERT INTO AISkill (SkillName, CategoryID) VALUES (@n, @c)', { n: req.body.name, c: Number(req.body.categoryId) });
  res.json({ ok: true });
}));
app.post('/api/admin/services', A, wrap(async (req, res) => {
  const b = req.body;
  await run('INSERT INTO AIService (CategoryID, ServiceName, Description, BaseRate) VALUES (@c, @n, @d, @r)',
    { c: Number(b.categoryId), n: b.name, d: b.description, r: Number(b.baseRate) });
  res.json({ ok: true });
}));
app.patch('/api/admin/services/:id', A, wrap(async (req, res) => {
  await run('UPDATE AIService SET IsActive = 1 - IsActive WHERE ServiceID=@id', { id: Number(req.params.id) });
  res.json({ ok: true });
}));
app.get('/api/admin/projects', auth('Admin', 'Manager'), wrap(async (req, res) => {
  res.json(await run(`SELECT p.ProjectID, p.Title, c.OrganizationName AS Client, sc.CategoryName, p.Budget, p.Deadline, p.Status,
                             (SELECT COUNT(*) FROM Proposal WHERE ProjectID=p.ProjectID) AS Proposals
                      FROM Project p JOIN Client c ON c.ClientID=p.ClientID JOIN SkillCategory sc ON sc.CategoryID=p.CategoryID ORDER BY p.PostedAt DESC`));
}));
app.get('/api/admin/proposals', A, wrap(async (req, res) => {
  res.json(await run(`SELECT pr.ProposalID, p.Title, f.FullName AS Freelancer, pr.BidAmount, pr.DeliveryDays, pr.Status, pr.SubmittedAt
                      FROM Proposal pr JOIN Project p ON p.ProjectID=pr.ProjectID JOIN Freelancer f ON f.FreelancerID=pr.FreelancerID ORDER BY pr.SubmittedAt DESC`));
}));
app.get('/api/admin/payments', A, wrap(async (req, res) => {
  res.json(await run(`SELECT pay.PaymentID, p.Title, pay.Amount, pay.PlatformFee, pay.Method, pay.Status, pay.PaymentDate
                      FROM Payment pay JOIN Assignment a ON a.AssignmentID=pay.AssignmentID JOIN Project p ON p.ProjectID=a.ProjectID ORDER BY pay.PaymentDate DESC`));
}));
app.get('/api/admin/disputes', A, wrap(async (req, res) => {
  res.json(await run(`SELECT d.DisputeID, p.Title, u.Email AS RaisedBy, d.Subject, d.Description, d.Status, d.Resolution, d.CreatedAt
                      FROM Dispute d JOIN Project p ON p.ProjectID=d.ProjectID JOIN Users u ON u.UserID=d.RaisedByUserID ORDER BY d.CreatedAt DESC`));
}));
app.patch('/api/admin/disputes/:id', A, wrap(async (req, res) => {
  await run('UPDATE Dispute SET Status=@s, Resolution=@r WHERE DisputeID=@id', { s: req.body.status, r: req.body.resolution || null, id: Number(req.params.id) });
  res.json({ ok: true });
}));

// --------------------------------------------------------------- reports -----
const R = auth('Admin', 'Manager');
app.get('/api/reports/kpis', R, wrap(async (req, res) => {
  const [k] = await run(`SELECT (SELECT COUNT(*) FROM Freelancer) AS Freelancers, (SELECT COUNT(*) FROM Client) AS Clients,
      (SELECT COUNT(*) FROM Project) AS Projects, (SELECT COUNT(*) FROM Project WHERE Status='Open') AS OpenProjects,
      (SELECT COUNT(*) FROM Project WHERE Status='In Progress') AS ActiveProjects, (SELECT COUNT(*) FROM Project WHERE Status='Completed') AS CompletedProjects,
      (SELECT ISNULL(SUM(Amount),0) FROM Payment WHERE Status='Completed') AS GrossVolume,
      (SELECT ISNULL(SUM(PlatformFee),0) FROM Payment WHERE Status='Completed') AS PlatformRevenue,
      (SELECT COUNT(*) FROM Dispute WHERE Status IN ('Open','Under Review')) AS OpenDisputes`);
  res.json({
    kpis: k,
    byCategory: await run(`SELECT sc.CategoryName, COUNT(p.ProjectID) AS Projects, ISNULL(SUM(p.Budget),0) AS Budget FROM SkillCategory sc
                           LEFT JOIN Project p ON p.CategoryID=sc.CategoryID GROUP BY sc.CategoryName ORDER BY Projects DESC`),
    skillDemand: await run(`SELECT TOP 8 s.SkillName, COUNT(*) AS Demand FROM ProjectRequirement r JOIN AISkill s ON s.SkillID=r.SkillID
                            GROUP BY s.SkillName ORDER BY Demand DESC`),
  });
}));
app.get('/api/reports/revenue', R, wrap(async (req, res) => {
  const r = await exec('sp_RevenueReport', { FromDate: req.query.from || null, ToDate: req.query.to || null });
  res.json(r.recordset);
}));
app.get('/api/reports/freelancers', R, wrap(async (req, res) => res.json(await run('SELECT * FROM vw_FreelancerSummary ORDER BY NetEarnings DESC'))));
app.get('/api/reports/clients', R, wrap(async (req, res) => res.json(await run('SELECT * FROM vw_ClientSummary ORDER BY TotalPaid DESC'))));
app.get('/api/reports/services', R, wrap(async (req, res) => res.json(await run('SELECT * FROM vw_ServiceReport ORDER BY FreelancersOffering DESC'))));
app.get('/api/reports/payments', R, wrap(async (req, res) => res.json(await run('SELECT * FROM vw_ProjectPaymentSummary ORDER BY AssignmentID'))));

app.listen(config.port, () => console.log(`Freelancing platform running at http://localhost:${config.port}`));
