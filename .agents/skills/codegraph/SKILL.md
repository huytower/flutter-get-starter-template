---
name: codegraph
description: Use CodeGraph to locate Dart/Flutter symbols, trace callers and cross-package contracts, and assess change impact in this workspace before broad file searches.
---

# CodeGraph for this workspace

Follow the root and package `AGENTS.md` rules. This is a project adapter for
[CodeGraph](https://github.com/colbymchenry/codegraph), not an upstream skill.

1. Use `codegraph_explore` through MCP first when available. Otherwise run
   `codegraph explore "<symbol, repository-relative file path, or question>"`
   from the repository root. Start with one focused question.
2. Trace affected callers and contract implementations before editing. For a
   bridge flow, ask for the contract, implementation and destination together.
3. Read the current source before changing it. Graph edges are navigation
   evidence; confirm dynamic dispatch, generated DI and routes in source.
4. Prefer the wallet feature as the reference. Demo examples are deprioritized.
   The checked-out SDK submodule is indexed read-only; never switch or update it.
5. After edits, allow the watcher to catch up. Use `codegraph sync` if results
   remain stale, and recheck the affected symbols before delivery.

If the CLI/index is unavailable, use focused `rg` and direct reads for the task.
Do not repeatedly retry an unavailable MCP tool or rebuild the index per query.
Setup, verification and update instructions: `docs/AGENT_TOOLING.md`.
