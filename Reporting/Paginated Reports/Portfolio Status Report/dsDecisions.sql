SELECT	dc.sensei_portfolio as [Portfolio Id],
		dc.sensei_portfolioname as [Portfolio Name],
		dc.sensei_decisionid as [Decision Id],
		dc.sensei_name as [Decision Name],
		dc.sensei_description as [Description],
		dc.statuscodename as [Status],
		dc.sensei_priorityname as [Priority],
		dc.sensei_duedate as [Due Date],
		dc.sensei_categoryname as [Category],
		dc.sensei_escalationrequiredname as [Escalation Required],
		dc.sensei_escalationmanagername as [Escalation Manager],
		dc.sensei_decisiondate as [Decision Date],
		dc.sensei_approvername as [Approver],
		dc.sensei_assignedtoname as [Assigned To],
		case 
			when dc.statuscodename <> 'Active' then 0
			when dc.sensei_duedate < Getdate() then 4 
			when dc.sensei_duedate is null then 3 
			else 1 
			end as StatusKPI,

		case 
			when dc.statuscodename <> 'Active' then 'Completed'
			when dc.sensei_duedate < Getdate() then 'Overdue' 
			when dc.sensei_duedate is null then 'Due Date Missing'
			else 'On Track' 
			end as StatusKPITooltip,
		dc.[sensei_includeinprogramreportname] as [Include in Program Report],
		dc.[sensei_includeinpsrname] as [Include in PSR],
		Decisions_URL = concat('https://',(@EnvironmentURL),'/main.aspx?appid=',app.appmoduleid,'&pagetype=entityrecord&etn=sensei_decision&id=',dc.sensei_decisionid)
   FROM [dbo].[sensei_decision] dc
        CROSS JOIN ( SELECT appmoduleid FROM [dbo].[appmodule] WHERE [uniquename] = 'sensei_kaizen') app
 
 WHERE dc.sensei_portfolio is not null
       and dc.sensei_portfolio = (@PortUID)
