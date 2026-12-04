# Tensorly - AI Projects and Services Freelancing Platform (PUSL2019 C1)

A working freelancing platform: **SQL Server database** + **Node.js/Express API** + **web UI**.

## Requirements
- Microsoft SQL Server 2017+ (Express/Developer/Docker all fine) with SQL authentication enabled and TCP/IP on port 1433
- SSMS or Azure Data Studio
- Node.js 18+

## 1. Create the database (run in this order)
1. `database/01_schema.sql` - database, 15 tables, constraints, indexes
2. `database/02_sample_data.sql` - 10+ meaningful rows per table
3. `database/03_programmability.sql` - 4 UDFs, 5 views, 3 triggers, 8 stored procedures

## 2. Configure and run the app
```
npm install
```
Edit `server/config.js` (server, user, password) or set `DB_SERVER`, `DB_USER`, `DB_PASSWORD`. Then:
```
npm start
```
Open http://localhost:3000

## Demo accounts (password for all: `Password@123`)
| Role | Email |
|---|---|
| Client | client1@aifreelance.com ... client10@aifreelance.com |
| Freelancer | freelancer1@aifreelance.com ... freelancer12@aifreelance.com |
| Admin | admin@aifreelance.com |
| Manager | manager@aifreelance.com |

## Features by role
- **Freelancer:** profile, AI skills and services, browse open projects, submit/withdraw proposals, manage accepted projects, view payments, review clients
- **Client:** profile, post projects with required skills, compare proposals, select a freelancer, pay (10% platform fee), review freelancers, suggested freelancers by skill match
- **Admin:** manage accounts, categories/skills/services, view projects/proposals/payments, resolve disputes
- **Manager/Admin reports:** KPIs, monthly revenue, category and skill demand, freelancer, client, service and payment reports

## Database objects (for the report)
- **Triggers:** `trg_Assignment_AfterInsert` (project -> In Progress, accept/reject proposals), `trg_Payment_AfterWrite` (close assignment/project when fully paid), `trg_Review_Validate` (reviews only after completion)
- **UDFs:** `fn_PlatformFee`, `fn_FreelancerRating`, `fn_ClientRating`, `fn_OutstandingAmount`
- **Views:** `vw_FreelancerSummary`, `vw_ClientSummary`, `vw_ProjectPaymentSummary`, `vw_ServiceReport`, `vw_OpenProjects`
- **Procedures:** `sp_RegisterUser`, `sp_PostProject`, `sp_SubmitProposal`, `sp_AcceptProposal`, `sp_RecordPayment`, `sp_FindFreelancersBySkill`, `sp_RevenueReport`, `sp_FreelancerReport`

## Try the triggers
Log in as `client1`, post a project, log in as a freelancer and bid, then as the client select the freelancer (trigger 1 fires), pay in full (trigger 2 fires), then both sides can review (trigger 3 allows it).

## Notes
- Passwords are stored as salted scrypt hashes; all queries are parameterised.
- The ER diagram, normalization, data dictionary and screenshots required by the brief are not included; they are for your group's report.
- **Academic integrity:** declare AI assistance for this code in your Generative AI Declaration, and make sure your group understands every part before presenting it.
