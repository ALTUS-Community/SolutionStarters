# Resource work and cost report: use cases

*For product management review · Based on the Altus Resource Model ABD · 11 December 2026 · Draft*

**10 of 11 requirements are ready in the Showcase model. Only the proof of concept is still to do.**

## <span style="color:green">**Confirmed by Chris**</span>

1. **Approved only.** Actual Work and Actual Cost count Approved timesheets only. *Confirmed 10 December 2026. Done 11 December 2026.*
2. **Two forecasts.** Show both: **Forecast Schedule Task Costs** (from the task plan) and **Forecast Resource Plan Costs** (from the resource plan). Both use rate for the date × hours, and they will differ when the two plans differ. *Confirmed 10 December 2026. Done 11 December 2026.*

## Use cases

### 1. Financial year dropdown · *Ready*
- **Requirement:** Financial year dropdown
- **Use case:** As a finance lead, I pick a financial year and every figure on the page covers that year only.
- **Today:** A financial year slicer exists and lists only years that have project or financial data.
- **What's needed:** Nothing.
- **Accepted when:** Picking a year shows only that year's months and figures.

### 2. Expandable matrix: Project → Resource · *Ready*
- **Requirement:** Expandable matrix: Project → Resource
- **Use case:** As a project manager, I expand my project and see each person who worked on it, or is planned to, on their own row.
- **Today:** Built on the Project By Resource, Project Resource Work and Project Resource Cost pages.
- **What's needed:** Nothing.
- **Accepted when:** Expanding a project lists its resources with their own values.

### 3. Monthly columns plus FY total · *Ready*
- **Requirement:** Columns: each month of the financial year + FY Total
- **Use case:** As a finance lead, I read one row left to right through the months of the financial year and see the FY total at the end.
- **Today:** Monthly columns run in financial-year order with a total at the end.
- **What's needed:** Nothing.
- **Accepted when:** The total equals the sum of the twelve months.

### 4. Planned Work, monthly and FY total · *Ready*
- **Requirement:** Measure: Planned Work (scheduled work)
- **Use case:** As a resource manager, I see how many hours each person is scheduled for on each project each month, from the task plan. For example, 8 h a day for 22 working days shows 176 h in September.
- **Today:** Planned Work takes day-by-day hours from the ABD API: the .mpp schedule, or a synthetic spread over Altus tasks.
- **What's needed:** Nothing. The PMs confirmed scheduled work always comes from tasks, not the resource plan.
- **Accepted when:** Monthly planned hours match the task assignments in Altus.

### 5. Monthly charts with cumulative lines for the year · *Ready*
- **Requirement:** Optional: monthly charts with cumulative lines that restart each financial year
- **Use case:** As a sponsor, I see monthly columns for planned and actual figures, with running-total lines that start again at zero at the start of each financial year.
- **Today:** Combo charts with cumulative lines exist for work and cost and restart at the start of the financial year. Actual lines stop at today.
- **What's needed:** Nothing.
- **Accepted when:** The cumulative line in the first month equals that month's value, and in the last month equals the FY total.

### 6. Different values for each resource · *Ready*
- **Requirement:** Different values per resource, not repeated project totals
- **Use case:** As an analyst, I put two resources on the same project side by side and see their own hours and cost, not the project total repeated on each row.
- **Today:** Work and cost are held at project × resource × day grain, which fixes the repeated project totals seen in the Portfolio model.
- **What's needed:** Nothing.
- **Accepted when:** Two resources on one project show different values that add up to the project total.

### 7. Actual Work from approved timesheets · *Ready · Confirmed*
- **Requirement:** Measure: Actual Work (approved timesheet hours)
- **Use case:** As a finance lead, I see hours actually worked by each person each month, counting approved timesheets only, so draft time does not inflate actuals.
- **Today:** Actual Work counts project hours on Approved timesheets only. Draft (396 h) and Submitted (261 h) timesheets are left out. The Timesheet Compliance page still shows all statuses.
- **What's needed:** Nothing.
- **Accepted when:** A draft timesheet adds nothing; once approved, its hours appear in the right month.

### 8. Forecast Schedule Task Costs · *Ready*
- **Requirement:** Measure: Forecast Schedule Task Costs
- **Use case:** As a project manager, I see the planned cost of each person each month: planned hours × their rate for that date. A pay-rate rise in January shows from January onward.
- **Today:** Planned hours × the cost rate in effect on each day, from the Altus resource cost rates, the same rule as Actual Cost. It replaces the old single cost per person. People who had no single cost now show a cost too.
- **What's needed:** Nothing. People with no cost rate for a day show blank for that day.
- **Accepted when:** For one resource and month, the cost equals planned hours × the rate in effect on each day. *Checked: Anna Gray moves from 150 to 160 on 1 February 2026.*

### 9. Actual Cost · *Ready · Confirmed*
- **Requirement:** Measure: Actual Cost
- **Use case:** As a finance lead, I see what each person's approved hours cost each month at the rate in effect on the day they worked.
- **Today:** Approved timesheet hours × the rate for the date. Draft and Submitted hours are left out.
- **What's needed:** Nothing.
- **Accepted when:** Actual Cost equals approved hours × the rate for the date, and reconciles to Financial Transactions at project level once the PM has imported timesheets.

### 10. Forecast Resource Plan Costs · *Ready*
- **Requirement:** Measure: Forecast Resource Plan Costs, shown next to Forecast Schedule Task Costs (confirmed by Chris)
- **Use case:** As a finance lead, I see the cost of the hours booked for each person in the resource plan each month, at their rate for that date, beside the cost from the task plan, so I can spot where the two plans disagree.
- **Today:** Approved resource plan hours × the rate for the date. It is shown as a column next to Forecast Schedule Cost on the Project By Resource and Project Resource Cost pages.
- **What's needed:** The PMs to confirm the hours. Most approved hours sit on lines with status "Set By Approver", and we count all approved hours.
- **Accepted when:** For one resource and month, the measure equals booked hours × the rate in effect, and project totals match the Financial Transactions forecast. *Checked: four projects match exactly, for example Employee Hardware Refresh at 936,000. Others differ where the forecast import is out of date.*

### 11. Proof of concept: 1 project, 2 resources, 1 month · <span style="color:red">*To do*</span>
- **Requirement:** 1 project, 2 resources, 1 month, reconciled to the Altus UI
- **Use case:** As the implementation partner, we check one project, two resources and one month in Altus and in Power BI, and all five measures match.
- **Today:** All five measures are built in the Showcase model.
- **What's needed:** Pick the project and month with the customer and reconcile in SQL, the Altus UI and Power BI.
- **Accepted when:** All five measures match for both resources, and the two resources show different values.

## Work still to do

| # | Item | Status | What's needed |
|---|---|---|---|
| 11 | Proof of concept: 1 project, 2 resources, 1 month | <span style="color:red">**To do**</span> | Reconcile one project, two resources and one month in SQL, the Altus UI and Power BI. |
| – | Publish | To do | Republish the Showcase model so the report shows the new figures. |
| – | Missing cost rates | To check | Markus Schneider has 1,122 approved resource plan hours but no cost rate. 680 approved hours have no person on the resource plan line. Their cost shows blank. |
| – | Resource plan status | To confirm | PMs to confirm counting approved hours on "Set By Approver" lines. |
| – | Other environments | To do | Apply the same changes to ReportDev and the Git source model. |
