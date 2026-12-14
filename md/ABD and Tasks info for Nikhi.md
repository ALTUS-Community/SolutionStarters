# ABD and Tasks info for Nikhi

Personal reference notes on where planned hours live in Altus and how they reach the Altus Resource Model ABD.

## Task plan vs resource plan

| | Task plan (schedule) | Resource plan |
|---|---|---|
| **What it is** | Tasks with assigned resources, dates and effort | Resource requests: hours booked per person per project |
| **Who usually fills it** | The PM building the plan, in Altus or Microsoft Project | The PM and resource manager (draft → proposed → approved) |
| **In the report** | Planned Work and Forecast Schedule Task Costs | Forecast Resource Plan Costs (approved hours) |
| **Feeds Financial Transactions?** | No | Yes. The "import resource forecasts" button turns these hours into forecast cost |

"Schedule" means the project's tasks: Altus tasks, or the tasks in the Microsoft Project (.mpp) plan, with resources assigned.

## Why the two can differ

Both plans are costed the same way, hours × the resource's rate for the date. They only match if the PM keeps them in step.

Example: Sam is booked for 160 h in the resource plan but assigned 120 h of tasks. Forecast Resource Plan Costs (from the resource plan) and Forecast Schedule Task Costs (from the tasks) will differ, and both are correct for what they measure.

## How the ABD API gets task hours

- The model calls `sensei_getassignmentbyday(projectid)` once for each project.
- For .mpp projects the hours come from the Microsoft Project plan. For Altus-task projects the API generates **synthetic data**, spreading each assignment's work across its dates.
- The API returns one entry per task assignment (task + resource), each with a list of days and hours.
- In the model this becomes `ABD API Info`: one row per project × task × resource × day.
- The API returns IDs and hours only. Names come from Projects, Tasks and Resources. There is no cost, rate or actual work.
- Errors and empty results are dropped silently, so a project the API fails on just has no planned work.

## How the rate for the date works

- Cost rates come from Altus `sensei_resourcecostrate` into the hidden table `Resource Cost Rate`: one row per person per rate, with the date the rate starts.
- For each day, the model uses the latest rate that started on or before that day. A rate with no start date applies from the beginning.
- The same rule is used for planned hours, resource plan hours and timesheets. A day with no rate shows a blank cost.

## Names we use

| Name | Comes from | Model table | Model measure |
|---|---|---|---|
| Planned Work | ABD API (tasks or .mpp) | ABD API Info | `Planned Work` |
| Forecast Schedule Task Costs | ABD API hours × rate for the date | ABD API Info + Resource Cost Rate | `Forecast Schedule Task Costs` |
| Forecast Resource Plan Costs | Approved resource plan hours × rate for the date | Resource Requests + Resource Cost Rate | `Forecast Resource Plan Costs` |
| Actual Work | Approved timesheets | Timesheet Info | `Actual Work` |
| Actual Cost | Approved timesheets × rate for the date | Timesheet Info | `Actual Cost` |

Each also has a running total for the financial year, for example `Cumulative Planned Work`.

On the report, the matrix columns are labelled **Forecast Schedule Cost** and **Forecast Resource Plan Cost**.

Cost rule (PM answer): resource rate for that date × hours. Financial Transactions use the same calculation, so they are a project-level cross-check, not the source of cost per person. They have no resource column.
