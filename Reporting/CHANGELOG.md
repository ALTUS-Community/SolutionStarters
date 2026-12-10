# Change log

## Unreleased

- Moved Altus Audit Model, Altus Hygiene Model, Altus Audit Report, Altus Hygiene Report, Altus Work, Altus Portfolio
  Intake and Altus Portfolio Innovation from `Standard Reports` to a new `Legacy` folder, keeping the `Data Models` and
  `Reports` layout. `Standard Reports` now holds three models and five reports.
- Altus Work, Altus Portfolio Intake and Altus Portfolio Innovation now bind to their model by
  `../../../../Standard Reports/Data Models/...`.
- `Deploy-PowerBIProject.ps1` deploys from `Standard Reports` by default, so the legacy items are only deployed with
  `-SourceRoot .\Legacy`.

## 4.0 (2026-12-08)

First release of this repository. It contains the Altus 4.0 standard Power BI content: five semantic models,
ten reports and three paginated reports, plus the scripts that deploy them. Later releases are added above this one.

### What is in 4.0

#### Semantic models

All five are TMDL projects and read from an Altus Dataverse environment.

| Model | Tables | Measures | Relationships | Notes |
|---|---|---|---|---|
| Altus Portfolio Model | 64 | 297 | 81 | Role `RLS_Work` (`User[Internal Email Address] = USERPRINCIPALNAME()`). It restricts only users assigned to it |
| Altus Resource Model | 26 | 54 | 21 | Includes the `Proposals` table and the intake measures used by the Portfolio Intake report |
| Altus Strategy Model | 47 | 53 | 56 | |
| Altus Hygiene Model | 9 | 26 | 3 | Data-quality checks for resources, projects, inactive resources and register items. Reads Dataverse over TDS |
| Altus Audit Model | 6 | 5 | 3 | Field-level change history for Project, Risk and Issue. Reads the Dataverse Web API (`audits` is not available over TDS) and needs an OData credential set in the Power BI service |

Calculated tables (for example `Date`, `Last Refresh` and the `Work ... KPI` helper tables) are empty until the model
has had a **full refresh** after deployment.

#### Reports

| Report | Model | Pages | Format |
|---|---|---|---|
| Altus Portfolio Governance | Portfolio | 6 | PBIR |
| Altus Program Governance | Portfolio | 11 | PBIR |
| Altus Project Governance | Portfolio | 19 | PBIR |
| Altus Resources Report | Resource | 5 | PBIR |
| Altus Strategy Report | Strategy | 3 | PBIR |
| Altus Hygiene Report | Hygiene | 5 | PBIR |
| Altus Audit Report | Audit | 3 | PBIR |
| Altus Work | Portfolio | 10 | legacy `report.json` |
| Altus Portfolio Intake | Resource | 5 | legacy `report.json` |
| Altus Portfolio Innovation | Portfolio | 3 | legacy `report.json` |

- Altus Hygiene Report and Altus Audit Report are the recovered Hygiene and Audit reports, rebuilt on new models in the
  4.0 style. Hygiene pages: Resource Hygiene, Project Hygiene, Inactive Resources, and Active Registers for inactive
  resources and for inactive projects. Audit pages: Project, Risk and Issue.
- The seven PBIR reports use the 1280 x 1000 canvas and the shared theme.
- The three legacy-format reports use a 1280 x 720 canvas and have been restyled to match the rest (page `#F9F9F9`,
  white rounded cards, hidden headers, dropdown slicers, 20pt bold card values) with
  `scripts/Set-LegacyReportStyle.ps1`. Open one in Power BI Desktop and save it to convert it to PBIR.

#### Paginated reports

Three Power BI paginated reports (`.rdl`) on Altus Dataverse data, each with the queries of its datasets exported to
`.sql` files beside it.

| Report | Parameter for the record |
|---|---|
| Altus Project Status Report | `ProjId` |
| Altus Program Status Report | `ProgId` |
| Altus Portfolio Status Report | `PortId` |

They are based on the files Altus publishes for the latest FR October release and prepared for partner distribution:

- **Environment-neutral.** The connection string is the placeholder
  `Data Source=YOUR-ORG.crm.dynamics.com;Initial Catalog=YOUR-ORG`. Edit it per customer in Report Builder, or change it
  after publishing with the Power BI REST API `Update Datasources` operation. The reports contain no organisation
  names, record GUIDs or commented-out debug queries.
- **Government clouds.** Record links work in GCC, GCC High and DoD. Pass `EnvironmentURL` as `<org>.<crmN>` (the
  existing form, `.dynamics.com` is added) or as a full host such as `contoso.crm.microsoftdynamics.us`.
- **Report time zone.** New hidden parameter `ReportTimeZone` (a Windows time-zone ID, default `UTC`) sets the time
  shown in the page footer. Add `&rp:ReportTimeZone=<zone>` to the embed URL.
- **Fonts and currency.** Only fonts that the Power BI service can export to PDF are used, and the currency symbol comes
  from the environment's transaction currency instead of a literal `$`.
- **Queries.** One `<DatasetName>.sql` per dataset, generated from the RDL by
  `scripts/Export-PaginatedReportQueries.ps1`. The RDL is the source of truth; do not edit the `.sql` files by hand.

#### Scripts

| Script | Purpose |
|---|---|
| `scripts/Deploy-PowerBIProject.ps1` | Deploys models and reports to a workspace through the Fabric REST API, with parameter overrides |
| `scripts/Set-LegacyReportStyle.ps1` | Applies the 4.0 look to a legacy `report.json` |
| `scripts/Export-PaginatedReportQueries.ps1` | Generates, and with `-Check` verifies, the paginated report `.sql` files |
| `scripts/Import-TemplateModel.ps1`, `scripts/Import-TemplateReport.ps1` | Import a model from a `.pbit` or a thin report from a `.pbix` into the project folders |
| `Setup-DevTools.ps1` | Installs the developer tools |

### Requirements

- Power BI Desktop (standalone build), PowerShell 7 and the Azure CLI for the models and reports.
- Power BI Report Builder for the paginated reports.
- A Power BI workspace you can write to, and credentials for the Altus Dataverse environment.
- Paginated reports use the Dataverse SQL (TDS) endpoint: **Enable TDS endpoint** must be on for the environment and each
  viewer needs access to it. No gateway is needed.
- Government clouds: Pro or PPU licences (no Free) or a Premium capacity; GCC supports EM and P capacities, not F SKUs.
  Use the Power BI host of your cloud (`app.powerbigov.us`, `app.high.powerbigov.us` or `app.mil.powerbigov.us`).

### Known issues and limitations

- **Altus Audit Model has not been run against real audit data.** It deploys and refreshes, and its logic was checked
  against sample rows, but the test environment has auditing switched off, so the refresh loaded no rows. The refresh
  needs an OData credential on the `/api/data/v9.2/audits` source (set it once in the Power BI service, under the
  model's data source credentials). Auditing must be enabled for the organisation and for Project, Risk and Issue.
- **Hygiene and Audit report layouts have been checked by field and measure, not by eye.** Every field reference was
  validated against the model and the measures were run with `executeQueries`, but the rendered pages were not viewed.
  The Hygiene register pages (inactive resource, inactive project) returned no rows in the test environment.
- **Paginated reports have not been rendered or run against Dataverse in this repository.** They were checked by loading
  each RDL through Report Builder's object model, compiling the new expressions and cross-checking fields against their
  queries. Nothing was verified in a government cloud.
- Paginated report queries still join the app module and the config settings with `CROSS JOIN`, compare option sets by
  label text in many places, and use `FORMAT` and `ROW_NUMBER() OVER`. A missing app module or a relabelled option set can
  blank a section. The Project report also has one number format that shows no currency symbol for positive values.
- Reports reference their model by relative path (`byPath`). Opening a report in Desktop uses the model folder beside it;
  `Deploy-PowerBIProject.ps1` rebinds it to the model it deploys. Not tested: opening each report in Desktop with this binding.
- `Deploy-PowerBIProject.ps1` uses the Fabric REST API. That API is not available in GCC, so deploy to GCC from Power BI
  Desktop instead. GCC High is possible with `-FabricApiBase` and `-PowerBIHost` but has never been run. See AGENTS.md.
- Model parameters (`Environment`, `Server`, `Database`, `WorkspaceId`) hold placeholders (`YOUR-ORG...`). Pass your own with
  `-Parameters` when deploying, or set them before the first refresh.
- Resources report: three hidden Resource Demand pages that existed in release 3.3 are not in 4.0.
- Strategy report: the `Show Projects`, `Show Ideas` and `Show Proposals` bookmarks still point at Goals that were removed
  from the page.
- Portfolio Governance report: seven visuals reference tooltip pages that do not exist.
- The restyled legacy reports (Work, Portfolio Intake, Portfolio Innovation) were checked page by page before the
  restyle and on the first page of each afterwards. The Portfolio Intake stage and funnel visuals need proposals that
  have a stage to show data.
