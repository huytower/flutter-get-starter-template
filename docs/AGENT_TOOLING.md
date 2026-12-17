# Agent tooling

These tools help agents find code and avoid unnecessary implementation. They do
not change Flutter runtime performance. No speed or token reduction is assumed
without a workload measurement.

## CodeGraph

[Upstream](https://github.com/colbymchenry/codegraph), pinned CLI version `1.6.7`.
Node.js 20–24 is supported by this package. From the repository root:

```powershell
npm install --global @colbymchenry/codegraph@1.6.7
$env:CODEGRAPH_TELEMETRY = '0'
codegraph init --yes --local-only
codegraph status
codegraph explore "WalletController" --max-files 3
```

`.codex/config.toml` registers the project MCP server using the CLI on PATH.
Restart the Codex session after installation; project config requires a trusted
project. The CLI works immediately even before the session reloads MCP tools.
Other agents can use the CLI through the root `AGENTS.md` guidance or configure
their MCP client with `codegraph serve --mcp --no-telemetry` from this directory.
No lifecycle hooks are required.

`codegraph.json` excludes local output/artifacts and Freezed copies; build/cache
folders and gitignored files are already skipped upstream. Scripts and tutorial
examples remain searchable but rank below product code. Generated DI and route
files that Git tracks remain available to trace static wiring. The checked-out
SDK submodule is indexed without updating its branch or commit.

The index stays in ignored `.codegraph/`; never commit it. While the MCP server
runs, its watcher refreshes changes. Use `codegraph sync` after edits if no watcher
is running. Run `codegraph index` after changing index configuration or upgrading
the CLI. Validate an upgrade with `status` and the symbol lookups above before
changing the pinned version here.

## Ponytail

[Upstream](https://github.com/DietrichGebert/ponytail) is vendored as the core
[project skill](../.agents/skills/ponytail/SKILL.md), with its MIT license and
[commit provenance](../.agents/skills/ponytail/UPSTREAM.md). The file is unmodified.
The root `AGENTS.md` directs coding tasks to this skill, so other agents can follow
it even if they do not auto-discover `.agents/skills`. In Codex it becomes
available on the next turn; invoke `$ponytail` explicitly if needed.

Only the core skill is installed. Optional review/audit/task-to-PR skills, mode
persistence and dashboards are not part of this project integration. Reuse is
subject to the canonical architecture: older violations are not patterns to copy.
Required localization, accessibility, validation and financial checks still apply.

To update, inspect the new upstream `skills/ponytail/SKILL.md`, copy it together
with its license, and record the exact source commit in `UPSTREAM.md`. Do not
replace this project's `AGENTS.md` with upstream instructions.
