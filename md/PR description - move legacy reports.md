## Summary

Moves models and reports that are no longer part of the standard set out of `Reporting/Standard Reports` into a new `Reporting/Legacy` folder, keeping the same `Data Models` / `Reports` layout.

AB#51851

### Moved to `Reporting/Legacy`

| Folder | Items |
|---|---|
| `Legacy/Data Models` | Altus Audit Model, Altus Hygiene Model |
| `Legacy/Reports` | Altus Audit Report, Altus Hygiene Report, Altus Portfolio Innovation, Altus Portfolio Intake, Altus Work |

`Standard Reports` now holds three models (Portfolio, Resource, Strategy) and five reports (Portfolio, Program and Project Governance, Resources Report, Strategy Report).

### Model bindings

- Audit and Hygiene reports moved with their models, so their `byPath` binding is unchanged.
- Altus Work, Altus Portfolio Intake and Altus Portfolio Innovation bind to the Portfolio and Resource models, which stay in `Standard Reports`. Their `definition.pbir` now points to `../../../../Standard Reports/Data Models/...`.
- Checked that every moved report's path resolves to an existing model folder.

### Docs

- `Reporting/README.md`: counts, folder table, new "Legacy models and reports" section, `Set-LegacyReportStyle.ps1` example path, `-Item` example.
- `Reporting/AGENTS.md`: layout table, dev-loop example, report template path, Hygiene and Audit note.
- `Reporting/CHANGELOG.md`: new Unreleased entry.
- Root `README.md`: Reporting summary count.

### Behaviour change

`Deploy-PowerBIProject.ps1` still defaults to `Standard Reports`, so legacy items are no longer deployed by default. Deploy them with `-SourceRoot .\Legacy` (the Portfolio or Resource model must already be in the workspace for Work, Intake and Innovation).

### Not tested

- Opening the moved reports in Power BI Desktop.
- A deploy with `-SourceRoot .\Legacy`.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
