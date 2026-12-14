# How the resource work and cost report gets its figures from Altus

*Draft · 11 December 2026*

Planned figures come from the project schedule, forecast figures from the resource plan, and actual figures from approved timesheets. All costs use each person's cost rate for the date. All five figures are now built in the Showcase model.

## Diagram

```mermaid
flowchart LR
    subgraph A["In Altus"]
        S["Project schedule<br/>Altus tasks or Microsoft Project plan"]
        R["Resource cost rates<br/>each person's rate, by effective date"]
        T["Timesheets<br/>hours logged each day"]
        RP["Resource plan<br/>hours booked for each person"]
    end
    subgraph B["What we work out"]
        PW["Planned Work<br/>hours per person per day<br/>✔ Ready"]
        PC["Forecast Schedule Task Costs<br/>planned hours × rate for the date<br/>✔ Ready"]
        AC["Actual Cost<br/>approved hours × rate for the date<br/>✔ Ready"]
        AW["Actual Work<br/>approved hours per person per day<br/>✔ Ready"]
        FC["Forecast Resource Plan Costs<br/>approved booked hours × rate for the date<br/>✔ Ready"]
    end
    REP["Resource work and cost report<br/>Financial year filter<br/>Project → Resource rows<br/>Monthly columns + year total<br/>Planned vs actual charts<br/>Running totals for the year"]
    S --> PW
    PW -- "× rate" --> PC
    RP --> FC
    R --> PC
    R --> FC
    R --> AC
    T --> AW
    AW -- "× rate" --> AC
    PW --> REP
    PC --> REP
    FC --> REP
    AC --> REP
    AW --> REP
```

If the diagram doesn't render where you open this file, here is the same flow in text:

| In Altus | What we work out | Status |
|---|---|---|
| Project schedule (Altus tasks or Microsoft Project plan) | **Planned Work**: hours per person per day | ✔ Ready |
| Project schedule + resource cost rates | **Forecast Schedule Task Costs**: planned hours × rate for the date | ✔ Ready |
| Resource plan + resource cost rates | **Forecast Resource Plan Costs**: approved booked hours × rate for the date | ✔ Ready |
| Timesheets + resource cost rates | **Actual Cost**: approved hours × rate for the date | ✔ Ready |
| Timesheets | **Actual Work**: approved hours per person per day | ✔ Ready |

All five feed the **resource work and cost report**: a financial year filter, project → resource rows, monthly columns plus a year total, planned vs actual charts and running totals for the year.

## In plain words

- **Planned Work** is the hours each person is scheduled for on each day, from the project's tasks: Altus tasks or the Microsoft Project plan.
- **Forecast Schedule Task Costs** is the planned hours × the person's cost rate on that day.
- **Forecast Resource Plan Costs** is the approved hours booked for each person in the resource plan × their rate on that day. It sits next to the cost from the tasks, so you can see where the two plans disagree.
- **Actual Work** is the hours people logged on approved timesheets. Draft, submitted and rejected timesheets are left out.
- **Cost** is always hours × the person's cost rate on that date, the same way Altus calculates project financials.
- The report shows every figure for each person on each project, month by month, so values are no longer repeated project totals.

## Still open

- **Publish:** the report shows the new figures once the Showcase model is republished.
- **People with no cost rate:** their cost shows blank. For example, Markus Schneider has approved resource plan hours but no cost rate in Altus.
- **Approved resource plan hours:** most approved hours sit on lines with status "Set By Approver". We count all approved hours. The PMs to confirm.
- **Proof of concept:** check one project, two people and one month against Altus.
