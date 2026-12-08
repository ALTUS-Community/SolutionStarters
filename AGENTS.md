# AGENTS.md

Instructions for AI agents (and humans who want the short version) working in the SolutionStarters mono-repo.
`README.md` is the human overview. If the two disagree, fix whichever is wrong.

## What this repo is

A mono-repo of Altus Solution Starters. Partners and clients clone it per Altus installation and use the areas they
need. Each top-level folder is an independent **area**: `Reporting/`, `Themes/` and `Tools/`.

## Rules

- **Read the area's own `AGENTS.md` first** when it has one (for example `Reporting/AGENTS.md`). It overrides this file
  for that folder. Paths in an area's docs are relative to that area.
- **Keep areas self-contained.** Scripts, tooling, release notes and docs live inside the area they serve. Do not add
  cross-area dependencies or repo-wide tooling at the root without asking.
- **Nothing environment-specific.** No customer names, tenant or workspace IDs, environment hosts, credentials or
  secrets. Use placeholders and let the user supply values at deploy time.
- **Keep README tables current.** Adding, renaming or removing an area means updating the table in `README.md`.
- **Partners fork this.** Prefer small, additive, clearly named changes to Altus-supplied files so downstream merges stay easy.

## Adding a new area

1. Create a top-level folder named for the area.
2. Add a `README.md`: what it is, who it is for, requirements, how to deploy or use it, status.
3. Add a `CHANGELOG.md` if it has releases, and an `AGENTS.md` if it has tooling or conventions.
4. Add a row to the table in the root `README.md`.
5. Check tracked paths stay well under the Windows 260 character limit from a typical clone location.

## Working practice (Altus staff)

- Work is tracked in **Azure DevOps only**, project `IPMO/Product Development`. No GitHub issues.
- Every PR description links its work item with `AB#<id>`. If you do not have one, ask; do not invent one.
- Change `main` via PR; never push to it directly. Do not force-push shared branches.
- Preferred technologies: PowerShell 7 for scripts, TypeScript with PNPM for browser code, C# for server code, Azure
  for hosting.

## When something in the repo is wrong or missing

If you find a gap in these instructions, or the repo contradicts them, say so in your reply and propose the fix to this
file. Keeping `AGENTS.md` accurate is part of the job.
