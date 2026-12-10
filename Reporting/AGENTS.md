# AGENTS.md

Instructions for AI agents (and humans who want the short version) working in the `Reporting/` folder of the
SolutionStarters repo. Paths below are relative to `Reporting/`; run the scripts from that folder.
`README.md` is the human overview; this file is the rulebook. If the two disagree, fix whichever is wrong.

## What this folder is

The source for Altus' standard Power BI content: semantic models (TMDL), reports, paginated reports, and
the scripts that deploy them. Models read from the **Altus Dataverse** environment. Everything under
`Standard Reports/` and `Paginated Reports/` are the 4.0 product; `scripts/` deploys and maintains them. `Legacy/`
holds older models and reports that are kept but not part of the standard set. The release
notes are in `CHANGELOG.md`.

## Layout

| Path | What it is | Touch it? |
|---|---|---|
| `Standard Reports/Data Models/<Name>/<Name>.SemanticModel/definition/` | TMDL semantic models: Altus Portfolio Model, Altus Resource Model, Altus Strategy Model. Each folder also holds `<Name>.pbip` and an empty `<Name>.Report` shell that exists only so the `.pbip` opens; it is not deployed | Yes, this is the main working area |
| `Standard Reports/Reports/<Name>/<Name>.Report/` | Thin reports bound to a model, one folder per report with its `<Name>.pbip`. 4.0 reports are PBIR (`definition/` folder) | Yes |
| `Legacy/Data Models/`, `Legacy/Reports/` | Older items kept for reference, same layout as `Standard Reports/`: Altus Audit Model and Altus Hygiene Model with their reports, plus Altus Work, Altus Portfolio Intake and Altus Portfolio Innovation (legacy `report.json` format, bound to models in `Standard Reports/` by `../../../../Standard Reports/Data Models/...`). Not deployed by default; use `-SourceRoot .\Legacy` | Only when asked |
| `Standard Reports/**/*.pbip` | Project files that open in Power BI Desktop | Rarely |
| `Paginated Reports/` | The Project, Program and Portfolio Status Reports (`.rdl`) plus generated `.sql` copies of their queries | When asked. Follow the "Paginated reports" section |
| `scripts/` | PowerShell 7 tooling: `Deploy-PowerBIProject.ps1`, `Set-LegacyReportStyle.ps1`, `Export-PaginatedReportQueries.ps1`, `Import-Template*.ps1` | Yes |
| `Setup-DevTools.ps1` | Installs developer tools | Rarely |
| `CHANGELOG.md` | Release notes: what is in each release and its known issues | Update with every change |

## Tooling

- **PowerShell 7** (`pwsh`) for all scripts. Scripts start with `#requires -Version 7.0`; Windows PowerShell 5.1 will not work.
- **Azure CLI** signed in to the tenant that owns the target workspace (`az login`). Deploys use the Fabric REST API with that session. No passwords or tokens are ever stored in the repo.
- **Power BI Desktop** (not the Store build) for visual edits and for converting legacy reports to PBIR (open, then Save).
- Tabular Editor 2 is optional for model edits. Plain text edits to TMDL are fine.
- **Power BI Report Builder** for paginated reports (`.rdl`). Install from the Microsoft Download Center; it is free.

## The dev loop

1. Branch from `main`: `feature/<workitem>-<short-name>`.
2. Edit TMDL or report files.
3. Deploy to a personal or dev workspace and look at the result:

   ```powershell
   pwsh .\scripts\Deploy-PowerBIProject.ps1 `
       -WorkspaceId <workspace-guid> `
       -Parameters @{ Environment = '<org>.crm6.dynamics.com'; Server = '<org>.crm6.dynamics.com'; Database = '<unique-db-name>'; WorkspaceId = '<workspace-guid>' } `
       -Item 'Altus Resource*'
   ```

   Use `-WhatIf` first. `-Item` takes wildcards over folder names. A report only deploys if its model is selected or already in the workspace.
4. After a model deploy, trigger a **full refresh**. Calculated tables (for example Date, Last Refresh, Proposals helpers) are empty until refreshed, and reports will show errors.
5. Verify: run DAX through the `executeQueries` API for numbers, and open the report to check every page renders with no error visuals.
6. Commit, push, open a PR.

### Hazards

- **Parameter overrides are mandatory.** Committed parameter values (`Environment`, `Server`, `Database`, `WorkspaceId`) are placeholders (`YOUR-ORG...`, an all-zero GUID), so a model cannot refresh until they are set. The deploy script overrides them in the uploaded copy only and never rewrites the repo. Never commit environment-specific values.
- The Fabric API cannot convert a legacy report to PBIR. Do not try `getDefinition?format=PBIR` on legacy reports. Use Desktop (open, save) if conversion is needed.
- A **service principal cannot use "My workspace"**. Pipelines need a shared workspace.
- Each report's `definition.pbir` binds to its model by relative path (`byPath`), and the deploy script rebinds it to the deployed model by name. Do not rename or move a model folder without updating every report that references it. Never commit a `byConnection` binding: it names a workspace and model ID.
- Do not run deploys against a shared or production workspace unless the user names that workspace.
- **Path length.** The longest tracked path is 227 characters from the `Reporting` folder (a custom visual file in
  Altus Project Governance). Cloned to `C:\Repos\SolutionStarters\` that is 262 characters, over the Windows 260 limit, so
  clone with `core.longpaths=true` (the quick start shows how) and keep the clone path short. Do not lengthen report or
  model folder names without checking `git ls-files` path lengths.

## Naming

- Every model and report is named `Altus <Name>` (for example `Altus Portfolio Model`, `Altus Work`). The same name is used
  for the folder, the `.pbip`, the `.SemanticModel` or `.Report` folder, and the `displayName` in `.platform`.
- Models end in `Model`; reports end in what they are (`Governance`, `Report`, or just the subject for `Altus Work`).
- The name is also the item name in the Power BI workspace. Renaming one makes the deploy script create a new item beside
  the old one in an existing workspace, and a report finds its model by this name, so rename a model only together with
  its folder and every `definition.pbir` that points at it.

## TMDL conventions

- Files are UTF-8 **without BOM**, **CRLF** line endings, **tab** indentation. Match the surrounding file. Mixed endings or spaces cause noisy diffs and sometimes parse failures.
- **Measure names are unique across the whole model**, not just the table. A duplicate fails the deploy. Search before adding (`Grep "measure 'Name'"`).
- Do not hand-write `lineageTag`. New objects without one are fine; Desktop adds them on the next save. Never change an existing one.
- Display names are part of the contract with reports. Renaming a table, column or measure breaks every report that uses it, including legacy `report.json` ones that reference fields as strings. Search all reports first and update them in the same change.
- Dataverse columns are aliased to friendly names in each partition's SQL (`x.sensei_field AS [Display Name]`). Add columns there, not with renames in Power Query.
- A new relationship goes in `relationships.tmdl`; a new table needs a `ref table` line in `model.tmdl`.
- Row-level security: the Portfolio model has role `RLS_Work`. It only affects users assigned to it. Do not add or loosen roles without being asked.

## Report conventions

The look and feel of the 4.0 reports (follow it for anything new):

- Theme: `Altus_Base_Theme30033391924438646.json` (in each report's `StaticResources/RegisteredResources`). Do not edit the theme per report.
- Page background `#F9F9F9`. Canvas 1280 x 1000.
- Bold 16pt textbox page title at (27, 15). Slicer row at y~62, KPI cards at y~152, charts at y~256, tables at y~555.
- Visuals are white cards with a 10px radius (slicers 7), header hidden, centered Segoe UI Semibold 10pt titles.
- Cards: 20pt bold value, category label hidden.
- Slicers are dropdowns with 10pt text.
- Tables: horizontal grid lines only, header 10pt Semibold grey `#666666`, values 9pt.
- For legacy-format reports, `scripts/Set-LegacyReportStyle.ps1` applies these rules without touching data bindings.

### Authoring a report with an AI agent

Reports are plain text (PBIR), so an agent can write them directly. The rules that keep the output valid and on-style:

1. **Start from an existing 4.0 report, never from scratch.** Copy `Legacy/Reports/Altus Hygiene Report` (tables, KPI cards,
   slicers, page filters) or `Altus Portfolio Governance` (charts) to `Standard Reports/Reports/Altus <New Name>/`, rename the
   `.pbip`, the `.Report` folder and `displayName` in `.platform`, and give `.platform` a new `logicalId` GUID. Keep
   `StaticResources/` (theme) and `definition/report.json` as they are. Drop `CustomVisuals/` and
   `publicCustomVisuals` unless the report uses one.
2. **Bind to the model by path.** `definition.pbir` is `version 4.0` with `datasetReference.byPath.path` of
   `../../../Data Models/<Model>/<Model>.SemanticModel`. Never `byConnection`.
3. **Page** (`pages/<id>/page.json`): `displayOption FitToPage`, 1280 wide, 1000 high, background `#F9F9F9`. Ids are 20
   hex characters and must match the folder name; list every page in `pages/pages.json`. A page-level filter that should
   not be editable uses `isHiddenInViewMode` and `isLockedInViewMode`.
4. **Layout grid** (24 px margin, 1232 px content width): title textbox y 14, subtitle y 50 (10pt grey), slicers y 84
   (216 x 56, 12 px gap), KPI cards y 152 (76 high, equal widths), main table y 244 to 984. A textbox clips its text
   when it is too short: allow at least 30 px for 11pt and 40 px for 16pt.
5. **Every field reference must exist in the model**: `Entity` is the table, `Property` the column or measure name,
   `queryRef` is `Entity.Property`. A wrong name does not fail the deploy; the visual shows an error at open time. Check
   each reference against the TMDL before deploying.
6. **Column widths and formatting** in a table are keyed by the `queryRef` (`Entity.Property`), not the display name.
7. Use measures that end in `+ 0` for counts, so a slicer selection with no rows shows 0 rather than blank.
8. Deploy with `Deploy-PowerBIProject.ps1`, refresh the model, then open **every page** and check for error visuals.
   An agent without a signed-in browser can still run each visual's measures and columns through `executeQueries`, but
   cannot see the layout. Say so in the PR.

### Hygiene and Audit

Both models and their reports are under `Legacy/`.

- **Altus Hygiene Model / Report.** Data-quality checks over Dataverse, read through the TDS endpoint like the other
  models. Each check is a 0/1 column on the row it describes (`Resource Hygiene`, `Project Hygiene`), summed into
  `Failed Checks`; register items are flagged by `Assigned To Inactive Resource` and `In Inactive Parent` in
  `Register Hygiene`. The report pages filter to rows with findings. Rule choices that differ from a naive reading:
  EAC over budget only counts when Budget is above zero; the 80 hour rule only counts when total effort is above zero;
  "inactive parent" includes Cancelled and Inactive projects and programs; a cost or sell rate of null or zero fails.
  Compare option-set **numeric values**, never label text.
- **Altus Audit Model / Report.** Field-level change history for Project, Risk and Issue. The `audits` table is **not
  available through TDS**, so the `Audit` table reads the Dataverse Web API (OData, `/api/data/v9.2/audits`) and parses
  the `changedata` JSON into one row per changed field. It needs its own credential: after the first deploy, open the
  model's settings in the Power BI service, **Data source credentials**, and sign in to the OData source with
  **Organizational account** (this cannot be done by script). Auditing must be enabled for the table and the field in
  Altus or Dataverse, and a long history makes the refresh slow and large. Fields listed in the `Audit Noise Fields`
  expression (system bookkeeping columns) are dropped. Old and new values are shown as Dataverse stores them in the
  audit record, so lookup changes may show ids rather than names. The refresh has not yet been run against real audit
  data (see CHANGELOG known issues). To audit another table, add its logical name to the `Audit` filter and
  `RecordType` mapping in `Audit.tmdl`, and add a page to the report.

## Paginated reports

### What is here

Three paginated reports on Altus Dataverse data: **Project**, **Program** and **Portfolio Status Report**. Each is
`Paginated Reports/<Name> Status Report/Altus <Name> Status Report.rdl`. Altus publishes them at
<https://docs.altus.pro/products/AltusPPM/Deployment/Reporting/Paginated/PGR.html> (files at
`.../Paginated/files/Altus_<Name>_Status_Report.rdl`). The published set is for the **latest FR October release only**;
for the GA release of October 2024 or earlier the docs point to the `ALTUS-Community/SolutionStarters` repo instead.

The repo copies are the docs-site files **plus a partner-distribution tidy-up** (environment-neutral, GCC-capable; the
list is under "Partner tidy-up" below). They are not byte-identical to what the docs site serves. Last refreshed from
the docs site on 2026-12-08.

### Source of truth and the `.sql` files

- The **RDL is the only source of truth**. The `<DatasetName>.sql` files beside it are **generated** by
  `scripts/Export-PaginatedReportQueries.ps1`, one per dataset. Never edit them by hand. After any RDL change run the
  script, and run it with `-Check` to prove there is no drift.
- To refresh from the docs site: download the three files, diff each against the repo copy (or against the previous
  upstream download, if you kept it, for example the commit "Refresh paginated reports from the Altus docs site" if it
  survived the merge), carry real upstream changes across, and re-apply the "Partner tidy-up" list below. Do not simply
  overwrite the repo copies: that silently reintroduces Altus org names, record GUIDs and the fixed-host link builder.
  Rerun the export script and add a CHANGELOG entry. Keep one copy of each report; do not park variants beside it.
- Edit RDLs as text with targeted replacements, and keep UTF-8 with BOM and CRLF. Do not re-save in Report Builder
  without a reason: it rewrites version and timestamp metadata and makes the diff hard to review.
- Check an edit loads with Report Builder's own object model (`Microsoft.ReportingServices.RdlObjectModel.dll` in
  `C:\Program Files\Power BI Report Builder`, from Windows PowerShell 5.1: `RdlSerializer.Deserialize`). It rejects bad
  structure. It does **not** compile expressions or run queries.

### How the reports run

- One data source, `Dataverse`: the Dataverse SQL (TDS) endpoint, authenticated as the **viewer** (SSO or OAuth2). No
  gateway, no stored password, and the viewer's Dataverse security applies. The environment needs **Enable TDS endpoint**
  on, and where user-level TDS control is on, each viewer needs the **Allow user to access TDS endpoint** privilege.
- All parameters are **hidden**. Altus's Report Viewer Config supplies them in the embed URL
  `.../rdlEmbed?reportId=<id>&rp:ProjId=${entityId}&rp:EnvironmentURL=<org>.<crmN>`. To open a report directly (for
  example to test), add the same `rp:` values to the report URL: the viewer cannot prompt for hidden parameters.

| Parameter | Meaning |
|---|---|
| `ProjId` / `ProgId` / `PortId` | The record to report on. No default. |
| `EnvironmentURL` | Used only to build record links. Either `<org>.<crmN>` (the existing form: `.dynamics.com` is added) or a full host such as `contoso.crm.microsoftdynamics.us` (used as is). The report decides by suffix (`.com`, `.us`, `.cn`). Separate from the connection string, so the two can disagree. |
| `ReportTimeZone` | Windows time-zone ID for the "Report date" footer, for example `Eastern Standard Time`. Default `UTC`. Set it per customer with `&rp:ReportTimeZone=Eastern%20Standard%20Time` in the embed URL. An invalid ID shows `#Error` in the footer only. |

### Partner tidy-up (re-apply after any docs-site refresh)

What differs from the files Altus publishes. Counts are per report as Project / Program / Portfolio.

- **Environment-neutral.** Connection string `Data Source=YOUR-ORG.crm.dynamics.com;Initial Catalog=YOUR-ORG;Encrypt=True;Authentication=ActiveDirectoryInteractive`
  (no `Trust Server Certificate=True`); `SecurityType` is `DataBase` in all three; each report has its own `rd:ReportID`.
  The commented-out `--Declare/--set @EnvironmentURL / @ProjUID` debug lines are removed from every query (11 / 15 / 13
  datasets).
- **Dead code removed.** Project `dsMilestones` (hardcoded host and project GUID, unused); `lookup_Project` in Program
  and Portfolio; the two embedded logos; the unused `Year Month` and `Year MonthName` columns and fields in each
  `dsFinancialTransactions`; `Dateadd(hour, 10, createdon) AS CreatedOn` in the nine `dsStatusUpdate` branches of Project
  and Program, with the outer `x.CreatedOn` projection and Program's `Created_On` field.
- **Record links.** The `@EnvironmentURL` query parameter is an expression that returns a full host: a value ending
  `.com`, `.us` or `.cn` is used as is, anything else gets `.dynamics.com`. The SQL no longer appends a fixed
  `.dynamics.com` (10 / 13 / 11 link builders). Project `Project_URL` no longer quotes the parameter name.
- **Report time zone.** Hidden parameter `ReportTimeZone` (default `UTC`) replaces the fixed `AUS Eastern Standard Time`
  in the footer, which now shows the zone and uses a numeric month in its round trip.
- **Fonts.** Arial Unicode MS to Arial (arrows, 8 text boxes each in Project and Program). Wingdings 3 triangle to
  `ChrW(9650)` in Arial in Program (9) and Portfolio (8), dropping the `= 3` clause from the font-size condition.
- **Currency.** The literal `$` number formats (16 / 28 / 16) take the symbol from `dsTransactionCurrency`, quoted inside
  the format so multi-letter symbols stay literal.
- **Assigned To.** Risk datasets select `sensei_assignedtoname`, not the phonetic `sensei_assignedtoyominame`.
- **Not changed** (needs a Dataverse org to test): see known issues 2 to 5 below.
### Environment values

- The connection string in the repo is a **placeholder**: `Data Source=YOUR-ORG.crm.dynamics.com;Initial Catalog=YOUR-ORG`.
  The report will not connect until the implementer edits it per customer in Report Builder (as the deployment
  procedure already requires), for example `contoso.crm9.dynamics.com` / `contoso` in GCC. After publishing, the Power BI
  REST API `Update Datasources` operation for RDL reports can do the same without editing the file.
- **Never commit a customer host, an Initial Catalog, a record GUID, a parameter default or a commented-out debug line
  that holds one** (for example `--set @ProjUID = '...'`). The only `dynamics.com` text allowed in an RDL is the
  `YOUR-ORG` placeholder and the `EnvironmentURL` suffix expression.

### Government clouds (GCC, GCC High, DoD)

We have had problems running these reports in GCC. Hosts differ by cloud (Microsoft Learn: "Dynamics 365 US Government",
"Power BI for US government customers"):

| Cloud | Dataverse host | Power BI service | Power BI REST API | Fabric REST API |
|---|---|---|---|---|
| Commercial (Oceania, as in the old files) | `<org>.crm6.dynamics.com` | `app.powerbi.com` | `api.powerbi.com` | `api.fabric.microsoft.com` |
| GCC | `<org>.crm9.dynamics.com` | `app.powerbigov.us` | `api.powerbigov.us` | not available |
| GCC High | `<org>.crm.microsoftdynamics.us` | `app.high.powerbigov.us` | `api.high.powerbigov.us` | `highapi.fabric.microsoft.us` |
| DoD | `<org>.crm.appsplatform.us` | `app.mil.powerbigov.us` | `api.mil.powerbigov.us` | not documented |

- Record links now work in all three clouds: pass `EnvironmentURL` as `<org>.crm9` (GCC) or the full host (GCC High,
  DoD). Nothing in a report may assume a commercial host.
- The documented embed URL starts `https://app.powerbi.com/rdlEmbed`. In a government tenant the Power BI host from the
  table must be used instead. That `rdlEmbed` works on the government hosts is expected but not verified.
- Licensing and capacity: no Free licences in government clouds (Pro or PPU, or a Premium capacity). GCC supports only
  EM and P capacities, not F SKUs. Dataverse sources cannot go through a gateway.
- **`Deploy-PowerBIProject.ps1` is commercial-first.** It talks to the Fabric REST API, which Microsoft documents as not
  available in GCC, so it cannot deploy there: publish the models and reports from Power BI Desktop, or use the Power BI
  REST API. For GCC High use `-FabricApiBase https://highapi.fabric.microsoft.us/v1` and `-PowerBIHost api.high.powerbigov.us`,
  after `az cloud set --name AzureUSGovernment` and `az login`. The `-TokenResource` audience for a government cloud and the
  XMLA host written into report bindings are not verified. The script has never been run in a government cloud.
- Not verified in any government tenant: opening and rendering the reports, that `sensei_kaizen` exists as an app module
  there, that the SQL endpoint accepts `ROW_NUMBER() OVER` and `FORMAT` (Microsoft's own pages disagree), PDF export of
  the KPI icons, and the Altus pre-consent step for the Altus applications.

### Authoring rules (anything new or edited)

- **Fonts:** use only families on Microsoft's Windows 11 font list (the "Introduction" list). The Power BI service
  supports only those for PDF export, and custom fonts are not supported. Wingdings, Arial, Calibri and Segoe UI Symbol
  are on it. **Wingdings 3 and Arial Unicode MS are not.** Use `ChrW(9650)` in Arial for the triangle and Arial for arrows.
- **Time:** no fixed UTC offsets or Windows time-zone IDs in expressions or SQL. Dataverse returns UTC and its SQL
  endpoint does not support `AT TIME ZONE`, so convert in the RDL from the `ReportTimeZone` parameter.
- **Culture and currency:** do not hardcode a culture in `FORMAT(...)` or an expression. Show the currency from
  `dsTransactionCurrency` (quoted inside the number format, so multi-letter symbols stay literal), never a literal `$`.
- **Hosts and links:** build record links from `@EnvironmentURL` only, never a literal host or a quoted parameter name.
- **Queries:** no org names or GUIDs. Compare option-set **numeric values**, not label text. Use `LEFT JOIN` for optional
  lookups such as the app module (a `CROSS JOIN` with a missing row returns no data at all). Select one active config
  row for `financialsSummariseTotals`. Filter every `UNION ALL` branch itself. Avoid `SELECT *`. If you remove a column
  from an inner query, check every outer `SELECT` and every declared `Field` that referenced it.
- **Tidy:** delete unused datasets, fields and embedded images.

### Known issues in the current files (as of 2026-12-08)

Fix these when touching the report, and delete the line when fixed.

1. **Untested.** Nothing has been rendered or run against Dataverse. The tidy-up was checked by loading each RDL
   through Report Builder's object model, compiling and executing the new expressions as VB against stub inputs, and
   cross-checking fields against queries.
2. **App-module `CROSS JOIN`** in nearly every dataset (no `sensei_kaizen` app module means no rows at all).
3. **Config-settings `CROSS JOIN`** in every financial dataset (two `financialsSummariseTotals` rows would double the
   totals; none would hide them).
4. **Label-text comparisons** (`statuscodename = 'Approved'`, `sensei_typename = 'Budget'` and similar) in 22, 34 and 28
   queries (Project, Program, Portfolio). A relabelled option set or a non-English user can zero the KPIs.
5. **`dsStatusUpdate`** (Project, Program) is a nine-branch `UNION ALL` where three branches have no project filter of
   their own and one (`Change Status KPI`) is never used by the layout.
6. **`FORMAT` and `ROW_NUMBER() OVER`** are used in several datasets; Microsoft's Dataverse SQL pages disagree on whether
   they are supported. Working today in commercial, unverified in GCC.
7. **One Project number format** (`#,0;(<symbol>#,0)`) shows no currency symbol for positive values. Probably unintended.
8. **No dataset timeouts**, and `Authentication=ActiveDirectoryInteractive` is in the stored connection string (needed
   for Report Builder preview; the service uses the stored credential).
9. **Deployment docs not yet updated for `ReportTimeZone`.** The docs page lists the embed URLs without it, so
   implementers get the `UTC` default until they add `&rp:ReportTimeZone=...`.

### Check before merging a paginated change

1. `pwsh .\scripts\Export-PaginatedReportQueries.ps1 -Check` reports no drift.
2. Each RDL loads through Report Builder's object model (see above), and BOM and CRLF are intact.
3. The report publishes to a dev workspace and opens with a real record (add the `rp:` parameters to the URL). Every
   page renders and no section is empty.
4. Click one link from each dataset and confirm it opens the right record in the right organisation.
5. Export a PDF from the service and check the KPI icons, the footer time and the page fit.
6. Search the RDL for committed environment values: `crm\d`, `dynamics\.com`, `altus`, and GUID literals. Only the
   placeholder, the host suffix expression, the data source ID and the report ID should remain.
7. For a government customer, repeat 3 to 5 in that cloud. Say in the PR if you could not.

## Altus internal workflow (git, work items and PRs)

This section is for Altus staff. Partners contributing from a fork can skip it: open a pull request that says what you
changed and what you tested.

- Work is tracked in **Azure DevOps only**, project `IPMO/Product Development`. No GitHub issues.
- Every PR description must link its work item with `AB#<id>`. If you do not have one, ask; do not invent one.
- The code lives in the GitHub repo `ALTUS-Community/SolutionStarters` (this folder is `Reporting/`). Change `main` via PR with a reviewer; never push to it directly.
- Commit messages: imperative summary line, then a short body of what and why. No secrets, no environment URLs with credentials.
- Do not force-push shared branches. Do not delete remote branches or tags without being asked.
- Releases land on `main` as a PR named after the release (for example "December 2026 New Release 4.0"). Ask before creating tags.

## Before you finish a change

1. Models still deploy (`-WhatIf` is not enough for TMDL: do a real deploy to a dev workspace).
2. Full refresh succeeded.
3. Every page of every affected report renders with no error visuals.
4. `CHANGELOG.md` has an entry for the change (report, page, what changed, why), under the next release.
5. The PR description says what you verified and did not verify (Altus staff: and lists the AB# work item).
6. Paginated report changes: run the "Check before merging a paginated change" list above, and list in the PR what you could not test.

## Do not

- Commit `.pbi/cache.abf`, `.pbi/localSettings.json`, `.env` files or any credentials. (`.gitignore` covers `.env`, `.pbi/localSettings.json` and `.pbi/cache.abf`; still check `git status` before adding Desktop output.)
- Put customer names, tenant ids, workspace names or IDs, environment hosts or secrets in files. Before a release, search for `crm\d`, `dynamics\.com`, `powerbi://`, `semanticmodelid` and GUID literals outside the placeholders.
- Rewrite large generated files wholesale (`report.json`, PBIR page JSON) when a targeted edit does the job; diffs must stay reviewable.
- Touch `Paginated Reports/` as part of unrelated work.

## When something in the repo is wrong or missing

If you find a gap in these instructions, or the repo contradicts them, say so in your reply and propose the fix to this file. Keeping `AGENTS.md` accurate is part of the job.
