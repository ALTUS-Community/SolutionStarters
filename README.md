# Altus Solution Starters

A mono-repo of starting points for Altus Partners and clients. You clone it once for each Altus installation, take the pieces
that installation needs, and adapt them.

Solution Starters are not part of the core Altus product and are not needed by every installation. They exist so you can
solve a specific customer need quickly and start from something that already works.

> **Disclaimer**
> Everything in this repository is provided "as is", without warranty of any kind, and is not covered by Altus product
> support or any service level agreement. It may be incomplete or contain errors. Review it, and test it in a
> non-production environment, before you use it with customer data or deploy it to a live Altus installation. You are
> responsible for how you use it, and for any changes you make to it.

## What is in the repo

Each top-level folder is a self-contained **area**. Open its README first.

| Area | What it gives you |
|---|---|
| [Reporting](Reporting/README.md) | Altus 4.0 Power BI content: three semantic models, five reports, three paginated status reports, and PowerShell scripts to deploy them to a workspace. Older models and reports are kept in `Reporting/Legacy` |
| [Themes](Themes/README.md) | Custom theme XML and header logo for per-environment theming of the modern Power Apps UI |
| [Tools](Tools/Timesheet-to-Finance-Sync-Flow/README.md) | Power Automate flows for operating Altus: [Timesheet to Finance Sync](Tools/Timesheet-to-Finance-Sync-Flow/README.md) and [External Task Sync Health Check](Tools/External-Task-Sync-Health-Check-Flow/README.md) |

## Using this repo for an Altus installation

1. Clone it (or fork it, see below) for the installation you are working on.
2. Pick the areas you need. Each README says what it requires and how to deploy it. Nothing in one area depends on
   another, so you can ignore or delete the areas you do not use.
3. Keep customer-specific values (organisation names, environment hosts, workspace or tenant IDs, credentials) out of
   anything you intend to share back. The starters ship with placeholders; supply real values at deploy time.

Two ways to work, depending on how much you change:

- **Use as is.** Clone, deploy, and pull updates from here when you want them.
- **Customise per installation.** Make a private fork or copy for that customer, keep this repo as an `upstream` remote,
  and merge from it when a new release is useful. Keep your changes to Altus-supplied files small so merges stay easy.
  Put customer-only additions in their own files.

Several areas have their own release notes (for example [Reporting/CHANGELOG.md](Reporting/CHANGELOG.md)). Check them
before you update an installation.

## How the repo is organised

- One folder per area, at the top level. Each has its own `README.md` for people and, where it has tooling or
  conventions, an `AGENTS.md` for AI agents and people who want the short rules (see [Reporting/AGENTS.md](Reporting/AGENTS.md)).
- Tooling, scripts and release notes live inside the area they serve, not at the root. An area can be understood, used
  and changed without reading the others.
- The root holds only this README, repo-wide settings and the [root agent instructions](AGENTS.md).

### Adding a new area

Create a top-level folder with a `README.md` that covers what it is, who it is for, what it needs, how to deploy it
and its status. Add a row to the table above. Add a `CHANGELOG.md` and an `AGENTS.md` if the area has releases or
conventions. See [AGENTS.md](AGENTS.md) for the full checklist.

## Notes on earlier content

The previous Audit Report, Hygiene Report and older Paginated Reports starters under `Reporting` were replaced by the
Altus 4.0 Reporting content, which supersedes the separate `Altus.PowerBI` repository. They are still available in this
repo's git history.

## Contributing: opening a pull request

Fixes and improvements are welcome. To contribute:

1. **Fork** the repo (Altus staff: clone it and branch directly), then create a branch from `main` named for the change,
   for example `fix/paginated-report-currency`. Never commit to `main` directly.
2. **Keep the change focused.** One area and one purpose per pull request, so it is easy to review.
3. **Follow the area's rules.** Read the area's `README.md` and, if it has one, its `AGENTS.md`
   (for example [Reporting/AGENTS.md](Reporting/AGENTS.md)). Update the area's `README.md` and `CHANGELOG.md` when
   your change affects what users see or do.
4. **Keep it environment-neutral.** No customer names, tenant or workspace IDs, environment hosts, credentials or
   other secrets, in files or in the pull request. Check `git status` and your diff before you commit.
5. **Test it** against a development environment, not production.
6. **Open the pull request** against `main` of `ALTUS-Community/SolutionStarters`. In the description say:
   - what the change is and why;
   - what you tested, and how;
   - what you did not test or could not test.
7. **Altus staff:** the description must also link the Azure DevOps work item with `AB#<id>`. If you do not have one,
   ask rather than invent one.
8. Respond to review comments by pushing further commits to the same branch. A reviewer merges once it is approved.

For a larger change, such as a new area or a restructure, talk to Altus first by raising a GitHub issue before you start.

## Support for Solution Starters

Altus Solution Starters are not supported as part of the core Altus product. They are shared with the Altus Community as
resources for partners to produce tailored customer solutions quickly. Some elements may be unfinished or have issues.
Please use GitHub issues to report problems or suggest improvements. If you have a fix in mind, submit a Pull Request.
Your contributions and collaboration help every partner create outstanding Altus experiences.
