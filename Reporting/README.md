# Reporting

Part of [Altus Solution Starters](../README.md). Every command below is run from this `Reporting` folder.

Altus' standard Power BI content for Altus PPM, release **4.0**: three semantic models, five reports, three paginated
status reports, and the scripts that deploy them. Everything reads from an Altus Dataverse environment. Older models
and reports that are kept but no longer part of the standard set are in `Legacy`.

See [CHANGELOG.md](CHANGELOG.md) for what is in the release and its known issues. [AGENTS.md](AGENTS.md) holds the
working rules (conventions, paginated report rules, government cloud notes) and is the best short reference for people
as well as AI agents.

## What is in the repo

| Folder | Contents |
|---|---|
| `Standard Reports/Data Models` | Three semantic models in TMDL: **Altus Portfolio Model**, **Altus Resource Model**, **Altus Strategy Model** |
| `Standard Reports/Reports` | Thin reports bound to those models (see below) |
| `Legacy` | Models and reports kept for reference but not deployed by default, in the same `Data Models` and `Reports` layout (see below) |
| `Paginated Reports` | The Project, Program and Portfolio Status Reports (`.rdl`), each with the queries of its datasets as `.sql` files |
| `scripts` | Deployment and maintenance scripts (PowerShell 7) |
| `Setup-DevTools.ps1` | Installs the developer tools |
| `CHANGELOG.md` | Release notes |

### Reports

Every model and report is named `Altus <Name>`, and the folder, `.pbip` and item name all match.

| Report | Model | Format |
|---|---|---|
| Altus Portfolio Governance | Portfolio | PBIR |
| Altus Program Governance | Portfolio | PBIR |
| Altus Project Governance | Portfolio | PBIR |
| Altus Resources Report | Resource | PBIR |
| Altus Strategy Report | Strategy | PBIR |

### Legacy models and reports

These live under `Legacy/Data Models` and `Legacy/Reports`. `Deploy-PowerBIProject.ps1` does not pick them up unless
you pass `-SourceRoot .\Legacy`.

| Item | Model | Format |
|---|---|---|
| Altus Audit Model | | TMDL |
| Altus Hygiene Model | | TMDL |
| Altus Audit Report | Audit (in `Legacy`) | PBIR |
| Altus Hygiene Report | Hygiene (in `Legacy`) | PBIR |
| Altus Work | Portfolio (in `Standard Reports`) | legacy `report.json` |
| Altus Portfolio Intake | Resource (in `Standard Reports`) | legacy `report.json` |
| Altus Portfolio Innovation | Portfolio (in `Standard Reports`) | legacy `report.json` |

Altus Work, Altus Portfolio Intake and Altus Portfolio Innovation bind to models in `Standard Reports`, so deploy that
model first: a report only deploys if its model is selected or already in the workspace. These three are restyled to
match the rest. Open each in Power BI Desktop and save if you want them converted to PBIR.

### Paginated reports

| Report | Folder | Record parameter |
|---|---|---|
| Altus Project Status Report | `Paginated Reports/Project Status Report` | `ProjId` |
| Altus Program Status Report | `Paginated Reports/Program Status Report` | `ProgId` |
| Altus Portfolio Status Report | `Paginated Reports/Portfolio Status Report` | `PortId` |

They run on the Dataverse SQL (TDS) endpoint as the viewer, so no gateway or stored password is needed. The `.rdl` file
is the source of truth: the `.sql` files beside it are generated from it and must not be edited by hand.

## Quick start: models and reports

You need Windows, Power BI Desktop (the standalone build, not the Store build), PowerShell 7 and the Azure CLI.

1. Clone the repo with long paths enabled and open a PowerShell 7 prompt in its `Reporting` folder. A few files are
   about 230 characters deep from `Reporting`, so on Windows a clone into a long folder path fails without this:

   ```powershell
   git clone -c core.longpaths=true https://github.com/ALTUS-Community/SolutionStarters.git
   cd SolutionStarters\Reporting
   ```
2. Install the tools (idempotent):

   ```powershell
   .\Setup-DevTools.ps1
   ```

3. Sign in with the account that can write to your target workspace:

   ```powershell
   az login
   ```

4. Open a model or report to look at it: double-click a `.pbip` file under `Standard Reports`, or open the
   `.SemanticModel` / `.Report` folder in an editor.
5. Deploy everything to a workspace and connect it to your Dataverse environment:

   ```powershell
   .\scripts\Deploy-PowerBIProject.ps1 `
       -WorkspaceId <workspace-guid> `
       -Parameters @{ Environment = '<org>.<crmN>.dynamics.com'; Server = '<org>.<crmN>.dynamics.com'; Database = '<unique-db-name>'; WorkspaceId = '<workspace-guid>' }
   ```

6. In the workspace, set the Dataverse credentials on the new semantic models and run a **full refresh**.
   Calculated tables stay empty until then.

Add `-WhatIf` to see what would happen, and `-Item 'Altus Resource*'` to deploy only some items. Parameters that a
model does not declare are ignored. Your repo files are never changed by a deploy.

## Quick start: paginated reports

You need Power BI Report Builder (free, from the Microsoft Download Center) and an environment with **Enable TDS
endpoint** turned on. Each viewer needs access to the TDS endpoint.

1. Open the `.rdl` in Report Builder and edit the `Dataverse` data source connection string for your environment, for
   example `Data Source=contoso.crm.dynamics.com;Initial Catalog=contoso`. The file ships with the placeholder
   `YOUR-ORG`. Use your own host for your cloud (see the table in AGENTS.md).
2. Publish the report to a workspace on a Premium, PPU or Fabric capacity. Or publish it first and change the data
   source afterwards with the Power BI REST API `Update Datasources` operation.
3. All parameters are hidden, so open the report with them in the URL:
   `https://app.powerbi.com/rdlEmbed?reportId=<id>&rp:ProjId=<project-guid>&rp:EnvironmentURL=<org>.<crmN>&rp:ReportTimeZone=Eastern%20Standard%20Time`
   Use `ProgId` or `PortId` for the other two reports. In a government cloud use that cloud's Power BI host
   (`app.powerbigov.us`, `app.high.powerbigov.us`, `app.mil.powerbigov.us`) and, for GCC High or DoD, pass the full
   Dataverse host as `EnvironmentURL`. Altus PPM supplies these values itself when a report is added to Report Viewer
   Config.
4. Check the page footer time, the record links, and a PDF export.

`EnvironmentURL` only builds the record links. `ReportTimeZone` is a Windows time-zone ID and defaults to `UTC`.

## How to make a change

### Change a semantic model

1. Create a branch from `main`.
2. Edit the TMDL under `Standard Reports/Data Models/<model>/<model>.SemanticModel/definition`, either in
   Desktop (open the `.pbip` and Save) or as plain text. Text edits need:
   - UTF-8 without BOM, CRLF line endings, tabs for indentation
   - Measure names unique across the model
   - no hand-written `lineageTag` values
3. If you rename or remove a table, column or measure, search every report for it and update them in the same change.
4. Deploy the model to a dev workspace, refresh it, and check the numbers with a DAX query.

### Change a report

1. Edit it in Power BI Desktop through its `.pbip` file, or edit the JSON for small changes.
2. Follow the shared look (theme, `#F9F9F9` page, white rounded cards, dropdown slicers). The full list is in AGENTS.md.
3. For legacy-format reports, apply the house style to everything at once:

   ```powershell
   pwsh .\scripts\Set-LegacyReportStyle.ps1 -ReportJson '.\Legacy\Reports\Altus Work\Altus Work.Report\report.json'
   ```

4. Deploy the report, open every page, and confirm no visual shows an error.

### Change a paginated report

1. Edit the `.rdl` as text, or in Report Builder. Keep it environment-neutral: no organisation names, host names or
   record GUIDs. The authoring rules are in AGENTS.md.
2. Regenerate the query files and confirm nothing drifted:

   ```powershell
   pwsh .\scripts\Export-PaginatedReportQueries.ps1
   pwsh .\scripts\Export-PaginatedReportQueries.ps1 -Check
   ```

3. Publish to a dev workspace and open it with a real record.

### Finish

1. Add an entry to `CHANGELOG.md` under the next release.
2. Commit, push, and open a pull request.
3. State in the pull request what you tested and what you did not.

## Scripts

| Script | Purpose |
|---|---|
| `scripts/Deploy-PowerBIProject.ps1` | Creates or updates models and reports in a workspace via the Fabric REST API. Applies parameter overrides and rebinds reports to the deployed models. Non-interactive, so pipelines can use it too |
| `scripts/Set-LegacyReportStyle.ps1` | Applies the 4.0 look to a legacy `report.json` without changing data bindings |
| `scripts/Export-PaginatedReportQueries.ps1` | Writes one `.sql` file per dataset from each paginated report; `-Check` fails if any file has drifted |
| `scripts/Import-TemplateModel.ps1` | Merges a model extracted from a `.pbit` into the PBIP folder without serialisation noise |
| `scripts/Import-TemplateReport.ps1` | Imports a published thin report (`.pbix`) into a PBIP report folder |
| `Setup-DevTools.ps1` | Installs PowerShell 7, Report Builder, Tabular Editor, pbi-tools |

## Things to know

- Deploying to "My workspace" works with a signed-in user. A service principal cannot use My workspace, so an automated
  pipeline needs a shared workspace.
- The committed model parameter values are placeholders (`YOUR-ORG...`). Pass `-Parameters` when you deploy, or edit the parameters in Desktop or the service, before refreshing.
- Each report points at its model folder by relative path and the deploy script rebinds it by model name, so keep model folder names and the reports' references in step.
- The Fabric API cannot convert legacy reports to PBIR. Use Desktop for that.
- Row-level security: the Portfolio model includes the `RLS_Work` role (`User[Internal Email Address] = USERPRINCIPALNAME()`).
  It restricts only users assigned to it.
- Government clouds (GCC, GCC High, DoD) use different Dataverse and Power BI hosts, and have licensing limits. The
  paginated reports are prepared for them but not yet verified there. `Deploy-PowerBIProject.ps1` cannot deploy to GCC (no
  Fabric REST API there); use Desktop to publish. Details are in AGENTS.md.

## Contributing

Open a pull request on GitHub (`ALTUS-Community/SolutionStarters`) with a clear description of the change and what you tested. For larger changes, talk to
Altus first. See [AGENTS.md](AGENTS.md) for conventions and [CHANGELOG.md](CHANGELOG.md) for what has changed.
