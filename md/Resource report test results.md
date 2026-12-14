# Resource work and cost report: test results

**Environment:** Showcase

*Tested 11 December 2026 · Draft*

**Result: 5 of 5 tests passed.** Each test compares the figures in Altus with the figures in the Power BI model.

## How we tested

- **Altus:** we only read the data and changed or saved nothing.
- **Power BI:** we read the Altus Resource Model ABD open in Power BI Desktop, after a refresh on 11 December 2026.
- **Report:** the report pages use the same measures as the model. They show these figures once the model is republished.

## Summary

| # | Test | Project | Result |
|---|---|---|---|
| 1 | Planned Work matches the project's tasks | Talent Experience Hub, Employee Hardware Refresh | ✔ Pass |
| 2 | Only approved timesheets count as Actual Work | Commercial Construction Site UK | ✔ Pass |
| 3 | Cost uses the right rate for the date | Anna Gray, January and February 2026 | ✔ Pass |
| 4 | Forecast Resource Plan Costs matches the resource plan | Employee Hardware Refresh | ✔ Pass |
| 5 | Financial year filter and monthly totals add up | Talent Experience Hub, FY 2026-27 | ✔ Pass |

## Test 1: Planned Work matches the project's tasks · ✔ Pass

- **What we checked:** each person's planned hours in the report match the hours on their tasks in Altus.
- **Where to look in Altus:** Projects → open the project → **Tasks** tab. Add up the effort of each person's tasks.
- **Pass if:** each person's total in Power BI equals their total in Altus.

**Talent Experience Hub**

| Person | Altus (hours) | Power BI (hours) |
|---|---|---|
| Architect | 320 | 320 |
| Business Analyst | 528 | 528 |
| Developer | 488 | 488 |
| Joe Portfolio Manager | 416 | 416 |
| Marketing | 1,928 | 1,928 |
| Product Manager | 800 | 800 |
| **Total** | **4,480** | **4,480** |

**Employee Hardware Refresh**

| Person | Altus (hours) | Power BI (hours) |
|---|---|---|
| Adam Hayes | 152 | 152 |
| Anna Gray | 176 | 176 |
| Anthon Bauer | 304 | 304 |
| Bill Builder | 536 | 536 |
| Ella Stone | 681 | 681 |
| Emma Reed | 704 | 704 |
| Ethan Taylor | 80 | 80 |
| Jake Carter | 40 | 40 |
| **Total** | **2,673** | **2,673** |

*Note: on Commercial Construction Site UK, which is scheduled in Planner Premium, the project total matches but 30 h sit with Emma Reed instead of Joe Portfolio Manager. That comes from the Planner Premium plan, not from Power BI.*

## Test 2: Only approved timesheets count as Actual Work · ✔ Pass

- **What we checked:** hours on Draft or Submitted timesheets are not counted.
- **Where to look in Altus:** **Timesheets**. Filter on the person and check each timesheet's status.
- **Pass if:** Power BI shows only the Approved hours.

**Commercial Construction Site UK**

| Person | Timesheet | Status in Altus | Hours in Altus | Counted in Power BI |
|---|---|---|---|---|
| Emma Reed | FY 2026-27 Week 14 | Approved | 6 | 6 |
| Emma Reed | FY 2026-27 Week 15 | Approved | 16 | 16 |
| Emma Reed | FY 2026-27 Week 16 | Approved | 40 | 40 |
| Joe Portfolio Manager | FY 2026-27 Week 15 | Draft | 44 | 0 |
| Joe Portfolio Manager | FY 2026-27 Week 16 | Approved | 40 | 40 |
| Joe Portfolio Manager | FY 2026-27 Week 19 | Draft | 31 | 0 |
| **Total** | | | **177** | **102** |

## Test 3: Cost uses the right rate for the date · ✔ Pass

- **What we checked:** when a person's cost rate changes, the cost changes from that date.
- **Where to look in Altus:** the person's **cost rates**. Anna Gray is 150 from 1 July 2024 and 160 from 1 February 2026.
- **Pass if:** January 2026 uses 150 and February 2026 uses 160.

**Anna Gray**

| Month | Figure | Hours | Rate | Expected cost | Power BI |
|---|---|---|---|---|---|
| January 2026 | Actual Cost | 176 | 150 | 26,400 | 26,400 |
| February 2026 | Actual Cost | 80 | 160 | 12,800 | 12,800 |
| February 2026 | Forecast Schedule Task Costs | 80 | 160 | 12,800 | 12,800 |

## Test 4: Forecast Resource Plan Costs matches the resource plan · ✔ Pass

- **What we checked:** approved resource plan hours × rate add up to the report figure, and the project total matches the forecast in Financials.
- **Where to look in Altus:** the project's **Resources** tab for the approved hours, and the **Financials** tab for the forecast.
- **Pass if:** the person totals agree, and the project total equals the Financials forecast.

**Employee Hardware Refresh**

| Person | Approved hours in Altus | Rate | Power BI cost |
|---|---|---|---|
| Anthon Bauer | 528 | 150 | 79,200 |
| Luke Adam | 1,032 | 150 | 154,800 |
| Max Reid | 872 | 150 | 130,800 |
| Mila Lane | 2,064 | 150 | 309,600 |
| Richard Kleinman | 872 | 150 | 130,800 |
| Ruby Hill | 872 | 150 | 130,800 |
| **Total** | **6,240** | | **936,000** |

**Altus Financials forecast:** Architect 154,800, Business Analyst 309,600, Developer 392,400 and HR 79,200, which makes **936,000**. This matches Power BI.

*Financials shows the forecast by role. The report shows it by person.*

## Test 5: Financial year filter and monthly totals add up · ✔ Pass

- **What we checked:** picking a financial year shows only that year, and the months add up to the year total.
- **Where to look:** the report's Project Resource Work page, with FY 2026-27 and Talent Experience Hub selected.
- **Pass if:** only July 2026 to June 2027 is shown, the months add up to the total, and Developer's July is 184 h.

**Talent Experience Hub, FY 2026-27, Planned Work**

| Jul-26 | Aug-26 | Sep-26 | Oct-26 | Nov-26 | Dec-26 | Jan–Jun 27 | FY total |
|---|---|---|---|---|---|---|---|
| 184 | 184 | 568 | 344 | 168 | 32 | – | **1,480** |

- The first day with work is 1 July 2026 and the last is 4 December 2026. Both are inside FY 2026-27.
- Developer's July 2026 is **184 h**, which matches Altus. Task 34, "Supply updated requirements and budgets based on departmental plans", gives 13 days × 8 h = 104 h. Task 35, "Obtain approval for updated plans and budgets", gives 10 days × 8 h = 80 h.
