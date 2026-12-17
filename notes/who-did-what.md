# Who did what

Running record of who worked on which part of the analysis. Keep it accurate and up to date. We use it to check the individual contribution statements, and the module lead may compare it with the commit history.

Add a row whenever someone does a meaningful piece of work. Be specific and honest.

| Date | Name | What they did | Files (code / outputs / notes) |
|------|------|---------------|--------------------------------|
| 2026-10-12 | | Set up GitHub repo and folder structure | whole repo |
|            | | | |

## Meetings

| Date | Attendees | Topics discussed | Actions agreed (who / what / by when) |
|------|-----------|------------------|----------------------------------------|
|      |           |                  |                                        |

## Roles agreed (update as the project develops)

- Repo owner / admin:
- Person who will submit the final zip on QMplus:
- Report compilation / formatting lead:
- Other:

## Shadman (kshadman247-cpu)

- **2026-11-13** – Coordination: proposed a group meeting to plan the project.
- **2026-11-14** – Planning: drafted a task plan covering all three analyses (logistic model for Q1, club effect / mixed model for Q2, goals scored and conceded for Q3, plus EDA, report writing and the Contribution Summary) and shared it with the group. See `notes/[plan file name]`.
- **2026-11-20** – Coordination: proposed a call to allocate tasks; offered to split the work and to attempt parts of every analysis so we could check each other's results.
- **2026-11-23** – Coordination: re-shared the task plan and proposed allocating tasks from it.
- **2026-12-03** – Coordination: organised an in-person session in the lab for 4 Dec (11–1) to allocate tasks. Added the task plan and decision log entry to the workspace.

- ## 3 Dec 2026

**Shadman**

- Read the project brief and summarised the submission requirements for the group: who submits the group report and Contribution Summary, the 2-PDF limit per person, keeping individual reports out of the workspace, and the workspace link and full names in the appendix.
- Proposed the three questions (injury risk, Ashford goals, playing time) and wrote up why each was chosen and which alternatives were dropped (see decision-notes.md, 3 Dec).
- Ran first-pass models for all three questions to check each was workable: model selection by AIC, early estimates, and the influential 8–0 match in Q2.
- Spotted that the GitHub Actions check (`r.yml`) is failing on the latest commit.

## 4 Dec 2026

**Shadman**

- Wrote the proposal document setting out the three questions, the justification for each, the rejected alternatives and a checklist against the brief's requirements.
- Proposed the task split for the five members and shared it with the group for agreement. [where and when]

  ## 17 Dec 2026

  **Aaron**

  Question 3:
- Carried out model selection using AIC and adjusted R-squared.
- Assessed final model using diagnostic checks(fittedvresiduals,Q-Q plot,Shapiro-Wilk,Breusch-Pagan and leverage).
- Interpreted the final model
- Summarised the findings
