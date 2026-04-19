# <PROJECT NAME>

> Replace this placeholder. Describe what the project does in one sentence.

## Stack

- **Language / runtime:** <e.g., Python 3.11, Node 20>
- **Framework:** <e.g., FastAPI, Express, Django>
- **Database:** <e.g., Postgres + Alembic>
- **Tests:** <e.g., pytest, vitest>
- **Lint / format:** <e.g., ruff, prettier>

## Commands

| Purpose | Command |
|---|---|
| Install dependencies | `<e.g., pip install -e .>` |
| Run dev server | `<e.g., uvicorn app:main --reload>` |
| Run tests | `<e.g., pytest>` |
| Lint | `<e.g., ruff check .>` |
| Format | `<e.g., ruff format .>` |
| Type check | `<e.g., pyright>` |
| Migrations | `<e.g., alembic upgrade head>` |

## Knowledge Base

This project has an Obsidian-backed wiki at `wiki/` (the Obsidian vault root). Distilled content lives one level deeper at `wiki/wiki/` (upstream convention — keeps `.raw/`, `_templates/`, etc. clean in Obsidian's file explorer).

**Read order — stop as soon as you have enough:**

1. `wiki/wiki/hot.md` — recent context (~500 words, auto-updated by hooks)
2. `wiki/wiki/index.md` — catalog of distilled wiki pages
3. `wiki/wiki/<domain>/_index.md` — domain sub-index
4. Individual `wiki/wiki/` pages
5. `wiki/.raw/` — source documents, **last resort only**

If `graphify-out/` exists, query `graphify-out/graph.json` and `graphify-out/GRAPH_REPORT.md` before grepping or opening many source files.

## Wiki skills available in this project

The wiki's machinery lives in `.claude/`, NOT in `wiki/` (which is pure content). Available:

| Skill / Command | Trigger | Purpose |
|---|---|---|
| `wiki` skill | `/wiki`, "set up wiki", "scaffold vault" | Orchestrator: scaffold or check vault status |
| `wiki-ingest` skill | "ingest <file>", "batch ingest" | Read source from `wiki/.raw/`, create distilled pages |
| `wiki-query` skill | "what do you know about X", "query:" | Read index, drill into 2-3 pages, answer |
| `wiki-lint` skill | "lint the wiki", "health check" | Find orphans, dead links, gaps |
| `save` skill / `/save` | `/save`, "file this conversation" | File current conversation as a structured wiki note |
| `wiki-ingest` agent | invoked by `wiki-ingest` skill | Parallel ingestion of multiple sources |
| `wiki-lint` agent | invoked by `wiki-lint` skill | Health check execution |

## Session Protocol

- A `SessionStart` hook reads `wiki/wiki/hot.md` silently. Restore that context — do not re-summarize unless asked.
- A `Stop` hook detects if `wiki/` was modified this session and prompts you to update `wiki/wiki/hot.md` if so.
- A `PostCompact` hook re-reads `wiki/wiki/hot.md` after context compaction.
- A `PostToolUse` hook auto-formats edited files and auto-commits `wiki/` changes.
- Manually trigger an update with `/handoff`.

## Project-Specific Rules

Domain rules live in `.claude/rules/`. Read them at session start if relevant to the current task.

## Engineering Standards

Universal engineering standards live at `~/.claude-codex/engineering-standards.md` (installed by the workflow installer). They apply to this project unless this file explicitly overrides a specific rule.
