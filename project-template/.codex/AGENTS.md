# <PROJECT NAME> — Codex Instructions

> Replace this placeholder with a one-sentence description of the project.

## Stack

- **Language / runtime:** <e.g., Python 3.11, Node 20>
- **Framework:** <e.g., FastAPI, Express>
- **Database:** <e.g., Postgres + Alembic>
- **Tests:** <e.g., pytest>

## Your Role in This Project

You are operating in **PLAN / REVIEW mode** (see `~/.codex/AGENTS.md` for the global role definition).

For this project specifically:
- Implementation plans go to `docs/plans/<YYYY-MM-DD>-<topic>.md`
- Reviews go to `docs/reviews/<YYYY-MM-DD>-<topic>.md`
- Decision records (from `tradeoff-analyzer`) also get copied into `wiki/wiki/concepts/` for long-term recall

Use these skills (defined globally):
- `implementation-planner` — when the user describes a feature or change
- `bug-analysis` — when the user reports broken behavior
- `tradeoff-analyzer` — when the user is choosing between approaches

Use the `critic` agent (defined globally) to adversarially review any implementation plan before the user takes it to Claude for execution.

## Wiki skills available to you

You have a **read-only / save-only** subset of the wiki skills. Building, ingesting, and scaffolding the wiki is Claude's job (Claude is the builder).

| Skill | Trigger | Purpose |
|---|---|---|
| `wiki-query` | "what do you know about X", "query:" | Read the wiki to inform planning, reviews, or tradeoff analysis |
| `save` | `/save`, "file this conversation" | File a planning conversation, decision record, or critic review as a wiki note |

If the user asks you to **ingest sources, scaffold the vault, or lint it**, tell them to run the request in Claude Code instead (Claude has the full set of wiki skills).

## Knowledge Base

The vault root is `wiki/`. Distilled content lives at `wiki/wiki/` (upstream convention).

**Read order — stop as soon as you have enough:**

1. `wiki/wiki/hot.md` — recent context (maintained by Claude during build sessions)
2. `wiki/wiki/index.md` — catalog of distilled wiki pages
3. `wiki/wiki/<domain>/_index.md`
4. Individual `wiki/wiki/` pages
5. `graphify-out/GRAPH_REPORT.md` and `graphify-out/graph.json` for code structure
6. `wiki/.raw/` — last resort

## Project-Specific Standards

Universal engineering standards live at `~/.claude-codex/engineering-standards.md` and apply unless this file overrides a specific rule. Project-specific architectural constraints (if any) live in `.codex/rules/` and are loaded automatically.

## Session Continuity

At session start, if `wiki/wiki/hot.md` exists, read it silently and load the context. Do not re-summarize unless asked or unless a directly-relevant blocker is recorded there.

When you produce a plan or review, save it to the appropriate `docs/plans/` or `docs/reviews/` file before signaling that you're done — the user will move it to Claude or use it as input for further work.
