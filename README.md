# Claude Code + Codex Workflow

> An opinionated, reproducible workflow for using **Claude Code** (build) and **Codex CLI** (plan/review) side by side, with an **Obsidian-backed knowledge vault** and a **graphify-built code graph** in every project. Install once per machine. Bootstrap any project in one command.

```
┌───────────────────────────────────────────────────────────────────────────┐
│                                                                           │
│   Claude Code (BUILD)            Codex CLI (PLAN / REVIEW / AUDIT)        │
│   ─────────────────              ─────────────────────────────            │
│   • executes plans               • implementation-planner                 │
│   • writes code                  • bug-analysis                           │
│   • runs tests                   • tradeoff-analyzer                      │
│   • updates wiki/hot.md          • critic (adversarial review)            │
│                                                                           │
│        ╲                                          ╱                       │
│         ╲                                        ╱                        │
│          ╲     project/wiki/     docs/plans/   ╱                          │
│           ╲    hot.md, index.md, concepts/...  ╱                          │
│            ╲      (Obsidian-backed)           ╱                           │
│             ╲_____________________________╱                               │
│                        │            │                                     │
│                        │  graphify-out/  (code structure graph)           │
│                        │            │                                     │
│                ~/.claude-codex/engineering-standards.md                   │
│                        (one canonical source)                             │
│                                                                           │
└───────────────────────────────────────────────────────────────────────────┘
```

---

## Table of Contents

1. [What this is](#1-what-this-is)
2. [Architecture](#2-architecture)
3. [Prerequisites](#3-prerequisites)
4. [Install — once per machine](#4-install--once-per-machine)
5. [Bootstrap — once per project](#5-bootstrap--once-per-project)
6. [The workflow](#6-the-workflow)
7. [The knowledge vault](#7-the-knowledge-vault-obsidiankarpathy-pattern)
8. [Graphify](#8-graphify-codebase-graph)
9. [Per-tool reference](#9-per-tool-reference)
10. [Engineering standards](#10-engineering-standards)
11. [Anti-patterns](#11-anti-patterns)
12. [Customizing](#12-customizing)
13. [Updating](#13-updating)
14. [Troubleshooting](#14-troubleshooting)

---

## 1. What this is

Two CLIs, one workflow:

- **Claude Code** builds. It executes plans, writes code, runs tests, commits, and updates the project's knowledge base.
- **Codex CLI** plans, audits, and reviews. It produces precise implementation plans, critiques them adversarially, diagnoses bugs, and weighs tradeoffs between approaches.

Three layers, each with a clear lifetime:

| Layer | Lives at | Installed how | Owns |
|---|---|---|---|
| **Global** | `~/.claude/`, `~/.codex/`, `~/.claude-codex/` | `global/install.sh` (once per machine) | Engineering standards, role definitions, cross-project agents/skills, permissions baseline |
| **Project** | `<project>/.claude/`, `<project>/.codex/` | `project-template/init-project.sh` (once per project) | Stack rules, project skills, sandbox rules, hooks, slash commands |
| **Knowledge** | `<project>/wiki/`, `<project>/graphify-out/` | Wiki: by `init-project`. Graph: by `/graphify .` | Session memory (hot cache), captured sources, distilled concepts, code graph |

**Session memory is automated.** A `SessionStart` hook reads `wiki/hot.md` at the start of every session. A `Stop` hook reminds the user to update it. The wiki **compounds** across sessions and across tools — unlike a manual `session_handoff.md`, it doesn't drift.

**Engineering standards are one canonical file.** Both Claude and Codex reference `~/.claude-codex/engineering-standards.md`. No drift. Change the standards in one place, both tools see it.

**The frontend stack is explicitly out of scope.** This workflow is designed for backend, infrastructure, data, and logic-heavy work. No UI/UX skills, no vibe-check, no design language extraction. If you need those, add them yourself; they're not bundled.

---

## 2. Architecture

```
claude-codex-workflow/          ← this repo
├── README.md                   ← you are here
├── shared/
│   └── engineering-standards.md       ← ONE canonical source, referenced by both tools
├── global/                     ← what gets installed to ~/.claude and ~/.codex
│   ├── install.{sh,ps1}
│   ├── uninstall.{sh,ps1}
│   ├── claude/
│   │   ├── CLAUDE.md                  ← Claude's "you are in BUILD mode" instructions
│   │   ├── settings.json              ← pruned plugin list, permissions baseline
│   │   ├── agents/document-agent.md
│   │   └── skills/commit/SKILL.md
│   └── codex/
│       ├── AGENTS.md                  ← Codex's "you are in PLAN/REVIEW mode" instructions
│       ├── config.toml
│       ├── agents/critic.toml         ← adversarial plan reviewer
│       └── skills/
│           ├── bug-analysis/
│           ├── implementation-planner/
│           └── tradeoff-analyzer/
└── project-template/           ← what gets copied into each project
    ├── init-project.{sh,ps1}
    ├── .claude/                       ← ALL Claude machinery
    │   ├── CLAUDE.md                  ← stack, commands, wiki read-order pointer, session protocol (stub)
    │   ├── settings.json              ← project permissions, extra directories
    │   ├── hooks/                     ← SessionStart (read hot.md), PostCompact, PostToolUse (format + auto-commit), Stop (prompt to update hot.md)
    │   ├── commands/                  ← /handoff, /plan, /verify, /review, /wiki, /save
    │   ├── agents/                    ← wiki-ingest, wiki-lint (Claude markdown agents)
    │   ├── skills/                    ← wiki, wiki-ingest, wiki-query, wiki-lint, save (5 wiki skills) + commit (global) + project-specific
    │   └── rules/                     ← stack.md.example + README
    ├── .codex/                        ← Codex machinery (consumer of the wiki)
    │   ├── AGENTS.md                  ← project-level Codex instructions (stub)
    │   ├── rules/default.rules        ← Codex sandbox allowlist
    │   └── skills/                    ← wiki-query, save (read/save subset only — Codex doesn't ingest or scaffold)
    ├── wiki/                          ← PURE OBSIDIAN VAULT (knowledge content only)
    │   ├── WIKI.md                    ← schema reference (documentation)
    │   ├── ATTRIBUTION.md             ← upstream MIT attribution (claude-obsidian fork)
    │   ├── .raw/                      ← sources go here (hidden in Obsidian)
    │   ├── wiki/                      ← distilled knowledge: hot.md, index.md, log.md, overview.md, concepts/, entities/, sources/, meta/
    │   ├── _templates/                ← Templater templates (concept, entity, source, question, comparison)
    │   ├── _attachments/              ← images, PDFs
    │   ├── .obsidian/                 ← pre-configured (graph view, CSS snippets, plugins list)
    │   └── bin/setup-vault.sh         ← Obsidian-side setup (CSS, snippets, downloads Excalidraw main.js)
    └── docs/
        ├── plans/                     ← Codex implementation plans
        └── reviews/                   ← Codex critic reviews
```

---

## 3. Prerequisites

**Both Mac/Linux and Windows:**
- [Claude Code CLI](https://claude.com/claude-code) — the build-side tool
- [Codex CLI](https://openai.com/codex) — the plan/review-side tool
- [Obsidian](https://obsidian.md) — free desktop app, used as the viewer for the wiki vault
- Node.js (Claude Code depends on it)
- Python 3.10+ (graphify depends on it)
- git

**Mac / Linux:**
- bash (ships with macOS / most Linux)

**Windows:**
- PowerShell 7+
- WSL or Git Bash — the wiki's `bin/setup-vault.sh` is a bash script. If you don't have bash available, install WSL (`wsl --install`). The core `install.ps1` and `init-project.ps1` are native PowerShell; only the wiki's Obsidian setup script needs bash.

---

## 4. Install — once per machine

```bash
# 1. Clone this repo somewhere permanent (you'll re-run install.sh after git pull)
git clone <repo-url> ~/code/claude-codex-workflow
cd ~/code/claude-codex-workflow

# 2. Install globally
# Mac/Linux:
bash global/install.sh
# Windows:
powershell global/install.ps1
```

**What it installs:**
- `~/.claude-codex/engineering-standards.md` — the canonical standards
- `~/.claude/CLAUDE.md`, `~/.claude/settings.json`
- `~/.claude/agents/document-agent.md`, `~/.claude/skills/commit/SKILL.md`
- `~/.codex/AGENTS.md`, `~/.codex/config.toml`
- `~/.codex/agents/critic.toml`
- `~/.codex/skills/bug-analysis/`, `~/.codex/skills/implementation-planner/`, `~/.codex/skills/tradeoff-analyzer/`

**What it preserves:**
The script **never touches user data**: `sessions/`, `history.jsonl`, `projects/`, `plans/`, `file-history/`, `shell-snapshots/`, `telemetry/`, `cache/`, Codex `auth.json`, Codex sqlite logs. Only config files this repo owns get overwritten, and they're backed up first to `~/.claude-codex/backups/<timestamp>/` before being replaced.

**After install:**

1. Open Claude Code and enable the recommended plugins:
   ```
   $ claude
   > /plugins
   ```
   Enable: `superpowers`, `claude-md-management`, `skill-creator`, `pyright-lsp`, `typescript-lsp`, `semgrep`.

2. Verify Claude is in BUILD mode:
   ```
   > What mode are you in?
   ```
   Response should mention "BUILD mode" from the global CLAUDE.md.

3. Open Codex and verify it loaded AGENTS.md:
   ```
   $ codex
   > What mode are you in?
   ```
   Response should mention "PLAN/REVIEW mode".

**To uninstall:** `bash global/uninstall.sh` (Mac/Linux) or `powershell global/uninstall.ps1` (Windows). Removes only files this repo installed and offers to restore the most recent backup.

---

## 5. Bootstrap — once per project

```bash
cd /path/to/your/project
bash ~/code/claude-codex-workflow/project-template/init-project.sh
# Windows:
powershell ~/code/claude-codex-workflow/project-template/init-project.ps1
```

**What it does:**

1. Verifies `.git` exists (warns if not).
2. Verifies the global install ran.
3. Copies `.claude/`, `.codex/`, `wiki/`, `docs/plans/`, `docs/reviews/` into the project (skips anything that already exists, asks before overwriting).
4. Runs `wiki/bin/setup-vault.sh` to configure Obsidian (graph view, CSS snippets, etc.).
5. Runs `wiki/bin/setup-multi-agent.sh` to symlink wiki skills into `~/.codex/skills/` so Codex sees them globally.
6. Runs `graphify install` for Claude Code (installs the `/graphify` skill).
7. Adds `wiki/.raw/`, `graphify-out/`, `.claude/settings.local.json` to `.gitignore`.
8. Prints next steps.

**After bootstrap:**

1. Open the project root in Obsidian (`File > Open folder as vault`).
2. Edit the stubs:
   - `.claude/CLAUDE.md` — add project name, stack, build/test/lint commands
   - `.codex/AGENTS.md` — same
   - `.claude/rules/stack.md.example` — rename to `stack.md`, replace with your stack's rules
3. Open Claude Code in the project and scaffold the wiki:
   ```
   > /wiki
   ```
4. Drop a first source into `wiki/.raw/` and ingest:
   ```
   > ingest your-first-source.md
   ```
5. After some code exists, build the graphify graph (one-time, incremental after that):
   ```
   > /graphify .
   ```
6. Enable Codex's graphify integration too (optional but recommended):
   ```bash
   graphify install --platform codex
   ```

---

## 6. The workflow

```
┌────────────────┐      ┌────────────────┐      ┌────────────────┐
│   1. Describe  │─────▶│   2. Codex     │─────▶│   3. critic    │
│   the task     │      │   produces     │      │   adversarial  │
│   in plain     │      │   plan via     │      │   review of    │
│   English      │      │   implement-   │      │   the plan     │
│   (to Codex)   │      │   planner      │      │                │
└────────────────┘      └────────────────┘      └────────────────┘
                                                         │
                                                         ▼
┌────────────────┐      ┌────────────────┐      ┌────────────────┐
│   6. Codex     │◀─────│   5. Claude    │◀─────│   4. Hand      │
│   reviews the  │      │   executes,    │      │   revised plan │
│   summary via  │      │   tests, and   │      │   to Claude    │
│   critic on    │      │   updates      │      │   (manual copy │
│   the diff     │      │   wiki/hot.md  │      │   between CLIs)│
└────────────────┘      └────────────────┘      └────────────────┘
         │
         ▼                    (loop if needed)
┌────────────────┐
│   7. Commit,   │
│   move on, or  │
│   back to 5    │
└────────────────┘
```

**Concrete example.** You want to add a rate-limiter to your API:

1. Open Codex in the project. Say: *"I want to add rate-limiting to the API. 10 requests per minute per user, returning 429 on limit hit."*
2. Codex invokes `implementation-planner`, produces a task list with file paths, acceptance criteria, and a dependency order. Saves to `docs/plans/2026-04-18-rate-limiter.md`.
3. Still in Codex, invoke the `critic` agent against that plan. It finds: no mention of how user identity is derived when unauthenticated requests come in. [SCOPE GAP]. Plan is revised.
4. Copy the plan file path. Open Claude in the same project.
5. Claude: *"Execute the plan in docs/plans/2026-04-18-rate-limiter.md"*. Claude reads it, asks one clarifying question if anything is genuinely ambiguous, writes code with TDD, runs tests, reports pass/fail, updates `wiki/hot.md` with what it did.
6. When Claude finishes, run `/review` in Claude — it writes the diff to `docs/reviews/2026-04-18-rate-limiter.md`. Bring that back to Codex, run `critic` again on the diff.
7. Commit.

**The tools never talk to each other directly.** You carry artifacts between them. This is deliberate — it keeps context windows small, decisions explicit, and mistakes auditable.

---

## 7. The knowledge vault (Obsidian/Karpathy pattern)

Every project has a `wiki/` folder that is a **pure Obsidian vault** — knowledge content only. It contains specs, architecture decisions, sources, and distilled concepts. **It does not contain any Claude or Codex machinery** (skills, agents, commands, hooks). Those live in `.claude/` and `.codex/` where each tool natively discovers them.

The vault pattern is Andrej Karpathy's "LLM Wiki" — popularized by [his gist](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) and implemented in [AgriciDaniel/claude-obsidian](https://github.com/AgriciDaniel/claude-obsidian). This repo's wiki is derived from that fork, with the machinery moved out and the visual/research extras (canvas, autoresearch, defuddle) stripped.

### The mechanism

```
project/
├── wiki/                       ← OBSIDIAN VAULT ROOT (open this in Obsidian)
│   ├── .raw/                     ← Hidden in Obsidian. Source documents: articles, PDFs,
│   │                               screenshots, meeting notes, transcripts. Immutable.
│   ├── wiki/                     ← Agent-generated distilled knowledge.
│   │   ├── hot.md                  ← Session memory cache (~500 words, auto-updated).
│   │   │                              THIS REPLACES session_handoff.md.
│   │   ├── index.md                ← Master catalog.
│   │   ├── log.md                  ← Append-only operation log.
│   │   ├── overview.md             ← Project executive summary.
│   │   ├── concepts/               ← Distilled concepts.
│   │   ├── entities/               ← People, products, services.
│   │   └── sources/                ← One page per ingested source.
│   ├── _templates/               ← Obsidian Templater templates.
│   ├── _attachments/             ← Images, PDFs.
│   ├── .obsidian/                ← Pre-configured (graph view, CSS).
│   ├── bin/setup-vault.sh        ← Obsidian-side setup (CSS, plugins).
│   ├── WIKI.md                   ← Schema reference (documentation).
│   └── ATTRIBUTION.md            ← Upstream MIT attribution.
│
├── .claude/                    ← All Claude machinery: skills, agents, commands, hooks
│   ├── skills/{wiki,wiki-ingest,wiki-query,wiki-lint,save}/
│   ├── commands/{wiki,save}.md
│   ├── agents/{wiki-ingest,wiki-lint}.md
│   └── hooks/hooks.json          ← reads wiki/wiki/hot.md, prompts updates
│
└── .codex/                     ← Codex machinery (read/save subset only)
    └── skills/{wiki-query,save}/
```

**Why two `wiki/` folders nested?** Upstream convention. The outer `wiki/` is the Obsidian vault root. The inner `wiki/` is the distilled-content folder, separate from `.raw/`, `_templates/`, etc. so Obsidian's file explorer stays clean. From the project shell, the hot cache is at `wiki/wiki/hot.md`. From inside Obsidian (vault-relative), it's `wiki/hot.md`.

### Why this saves tokens

A naive RAG approach stuffs 50K+ tokens of raw sources into context per query. The wiki approach:

1. `SessionStart` hook silently loads `wiki/wiki/hot.md` (~500 words = ~700 tokens).
2. When you ask a question, Claude/Codex reads `wiki/wiki/index.md` (~300 tokens) and picks 2-3 distilled wiki pages (~600 tokens each).
3. Total: ~2-3K tokens instead of 50K. Same question, same quality answer.

And the wiki **compounds**. Every ingest, every `/save`, every `lint the wiki` enriches the knowledge base. Knowledge from Monday's session is still there for Friday's session, for your teammate's session next month, across both Claude and Codex.

### Read order (both tools follow it)

Both `CLAUDE.md` and `AGENTS.md` encode this read order. Tools stop as soon as they have enough context. Paths are from the project root:

1. `wiki/wiki/hot.md` (recent context)
2. `wiki/wiki/index.md` (catalog)
3. `wiki/wiki/<domain>/_index.md` (domain sub-index)
4. Individual `wiki/wiki/` pages
5. `wiki/.raw/` — **last resort only**

### Daily operations

| You say / do | What happens |
|---|---|
| Drop a file into `wiki/.raw/` | Just sits there until ingested |
| `ingest your-file.md` (to Claude) | Claude creates 8-15 distilled pages in `wiki/wiki/`, updates index, logs the action |
| `ingest all of these` | Batch ingestion (uses `wiki-ingest` agent for parallelism) |
| `what do you know about X?` | Claude/Codex reads index, loads 2-3 pages, synthesizes answer |
| `/save` (in Claude or Codex) | Files the current conversation as a structured wiki note |
| `lint the wiki` (Claude only) | Finds orphans, dead links, gaps. Do this every 10-15 ingests. |
| `/handoff` (in Claude) | Manually updates `wiki/wiki/hot.md` (in case the Stop hook didn't) |
| Session starts | `SessionStart` hook silently loads `wiki/wiki/hot.md` |

### hot.md replaces session_handoff.md

Previously you may have maintained a `.claude/session_handoff.md` by hand. That's replaced: `wiki/wiki/hot.md` is updated automatically when the `Stop` hook detects wiki changes (or via `/handoff` to force it). No more "oh I forgot to update the handoff."

If you're migrating an existing project that has a `session_handoff.md`, copy its content to `wiki/wiki/hot.md` once, then delete the old file. The `session-start.sh` hook has a legacy fallback that'll read the old file for a session while you transition.

---

## 8. Graphify (codebase graph)

[Graphify](https://github.com/safishamsi/graphify) builds a queryable knowledge graph of your codebase. It runs three passes: AST extraction (tree-sitter, no LLM), audio/video transcription if relevant, and Claude-subagent extraction of docs/PDFs. Output is an interactive HTML graph, a queryable `graph.json`, and a `GRAPH_REPORT.md` with god-nodes and suggested questions.

### What it replaces

Without graphify, when Claude or Codex needs to understand how a module fits into the larger codebase, it reads files. Possibly many files. That's 20-50K tokens per orientation pass.

With graphify, both tools can query `graphify-out/graph.json` and `graphify-out/GRAPH_REPORT.md` — a few thousand tokens — to get the structural picture. According to graphify's authors, **~71x fewer tokens per query** compared to reading raw source.

### When it matters most

- **Codex planning a refactor or reviewing a PR** — structural context is the whole game.
- **Claude orienting before a multi-file change** — grep alone often misses cross-file relationships.
- **Either tool answering "what does X depend on?"** — graph queries are deterministic, grep is fuzzy.

### Installation

`init-project.sh` runs `graphify install` automatically (for Claude). To add Codex support:

```bash
cd /your/project
graphify install --platform codex
```

This installs a PreToolUse hook in `.codex/hooks.json` that nudges Codex to query the graph before reading raw files.

### Building the graph

Run once after there's code worth graphing:

```
> /graphify .       (inside Claude, from project root)
```

Subsequent runs are incremental — only changed files are re-processed (SHA256-cached).

### Outputs

- `graphify-out/graph.html` — interactive graph, open in any browser
- `graphify-out/graph.json` — queryable JSON (both tools read this)
- `graphify-out/GRAPH_REPORT.md` — god-nodes, surprising connections, suggested questions
- `graphify-out/cache/` — SHA256 cache

`graphify-out/` is gitignored by `init-project.sh`. Each teammate builds their own graph locally. Cheap and fast.

### `.graphifyignore`

If you want to exclude folders (vendored code, generated files), drop a `.graphifyignore` at the repo root:

```
vendor/
node_modules/
dist/
*.generated.py
```

Same syntax as `.gitignore`.

---

## 9. Per-tool reference

### 9a. Claude Code (build-side)

**Global config (what install puts in `~/.claude/`):**

| File | Purpose |
|---|---|
| `CLAUDE.md` | "You are in BUILD mode." Role, interaction prefs, session protocol, pointer to engineering standards |
| `settings.json` | Permission allowlist/denylist, plugin list, `effortLevel: high`, `advisorModel: opus` |
| `agents/document-agent.md` | Generic multi-phase documentation agent |
| `skills/commit/SKILL.md` | Granular, detailed git commit history skill |

**Plugins enabled by default** (install them via `/plugins`):
- `superpowers` — brainstorming, planning, TDD, debugging, code review
- `claude-md-management` — keeps CLAUDE.md files clean
- `skill-creator` — scaffolding for new skills
- `pyright-lsp`, `typescript-lsp` — language intelligence
- `semgrep` — static security analysis

**What we removed from a typical Claude setup** (cut intentionally):
- `coderabbit` — overlapping with Codex's review role
- `frontend-design`, `ui-ux-pro-max`, `vibe-check` — frontend
- `code-simplifier` — noisy auto-triggers

**Project-level slash commands** (installed by `init-project` into `.claude/commands/`):

| Command | What it does |
|---|---|
| `/handoff` | Distill current session into `wiki/wiki/hot.md`, log to `wiki/wiki/log.md` |
| `/plan` | Outline implementation plan before coding (for 3+ file changes) |
| `/verify` | Run tests for files modified since last commit; report pass/fail |
| `/review` | Save current diff to `docs/reviews/` for Codex critic to review |
| `/wiki` | Wiki orchestrator — scaffold a new vault or check setup status |
| `/save` | File the current conversation as a structured wiki note |

**Project-level wiki skills** (installed by `init-project` into `.claude/skills/`):

| Skill | Trigger | Purpose |
|---|---|---|
| `wiki` | `/wiki`, "set up wiki" | Orchestrator and scaffold |
| `wiki-ingest` | "ingest <file>", "batch ingest" | Read source, create distilled pages |
| `wiki-query` | "what do you know about X" | Read index, drill into relevant pages |
| `wiki-lint` | "lint the wiki" | Find orphans, dead links, gaps |
| `save` | `/save` | File current conversation as wiki note |

**Project-level wiki agents** (installed into `.claude/agents/`):
- `wiki-ingest` (parallel ingestion of multiple sources)
- `wiki-lint` (health check execution)

**Project-level hooks** (installed by `init-project` into `.claude/hooks/`):

| Event | Hook | Purpose |
|---|---|---|
| `SessionStart` | `session-start.sh` + prompt | Silently loads `wiki/wiki/hot.md` into context |
| `PostCompact` | prompt | Re-reads `wiki/wiki/hot.md` after context compaction |
| `PostToolUse` (Edit/Write) | `format-on-edit.sh` + auto-commit | Auto-formats edited files; auto-commits `wiki/` changes |
| `Stop` | inline check | If `wiki/` was modified this session, prompts to update `wiki/wiki/hot.md` |

### 9b. Codex CLI (plan/review side)

**Global config (what install puts in `~/.codex/`):**

| File | Purpose |
|---|---|
| `AGENTS.md` | "You are in PLAN/REVIEW mode." Role, available skills, output conventions |
| `config.toml` | Personality `pragmatic`, default model, plugin enablement, project trust levels |
| `agents/critic.toml` | Adversarial plan reviewer. 6-step process finding scope gaps, dependency errors, underspecification, missing error cases, untestable acceptance criteria, architectural violations |
| `skills/bug-analysis/` | 6-phase structured bug diagnosis |
| `skills/implementation-planner/` | Produces the precise plan format `critic` expects |
| `skills/tradeoff-analyzer/` | 8-phase decision hygiene with Decision Record output |

**Project-level wiki skills** (installed by `init-project` into `.codex/skills/`):

| Skill | Trigger | Purpose |
|---|---|---|
| `wiki-query` | "what do you know about X" | Read the wiki to inform planning, reviews, tradeoff analysis |
| `save` | `/save` | File a planning conversation, decision record, or critic review as a wiki note |

Codex does **not** get `wiki`, `wiki-ingest`, or `wiki-lint`. Building, ingesting, and scaffolding the wiki is Claude's job. If the user asks Codex to ingest, Codex tells them to switch to Claude.

**Output convention**:
- Plans → `docs/plans/YYYY-MM-DD-<topic>.md`
- Reviews → `docs/reviews/YYYY-MM-DD-<topic>.md`
- Decision records → also copied into `wiki/wiki/concepts/` for long-lived decisions

---

## 10. Engineering standards

One canonical source: `~/.claude-codex/engineering-standards.md` (installed from `shared/engineering-standards.md`). Both Claude and Codex reference it from their global config.

**17 sections:**
1. Mindset
2. Before writing code
3. Test-driven development
4. Error handling
5. Logging
6. SOLID & modularity
7. Configuration
8. Naming
9. Database & migrations
10. API design
11. Security
12. Git discipline
13. Documentation
14. Performance
15. Concurrency
16. Dependencies
17. Self-review checklist

**Change it once, both tools follow the new version.** `git pull` + `bash global/install.sh` re-installs the updated standards file. Old version backed up automatically.

---

## 11. Anti-patterns

Lessons from running this workflow on real projects. If you find yourself doing any of these, stop and reset.

| Anti-pattern | Why it's bad | Fix |
|---|---|---|
| **Kitchen-sink session** | Context bloat, confused responses | `/clear` between unrelated tasks |
| **Correction spiral** (3+ attempts on the same fix) | Burns tokens, rarely converges | `/clear` after 2 failures, rewrite the prompt with lessons learned |
| **Bloated CLAUDE.md** (200+ lines) | All instructions followed less reliably | Prune to 60-150 lines; move detail to skills or wiki |
| **Trust without verification** | Plausible-looking code with subtle bugs | Always `/verify` or run tests manually, always review diffs |
| **Using Claude as a linter** | Expensive, inconsistent | Use ruff/prettier + the auto-format hook |
| **Infinite exploration** | Claude reads 100 files without converging | Scope narrowly; use subagents; use graphify |
| **Auto-generated CLAUDE.md** (from `/init`) | Bloated and generic | Hand-craft every line |
| **Skipping plan mode for multi-file changes** | Solves the wrong problem | Always `/plan` for 3+ file changes |
| **One-shot mentality** | No discussion before implementation | Ask for analysis before code; use Codex to plan first |
| **Ignoring thrashing** | Claude retries the same failing approach | `Escape`, redirect strategy |
| **Reading `wiki/.raw/` before `wiki/wiki/`** | Token waste; the whole point of the vault is distillation | Enforce the read order; remind Claude/Codex if they skip ahead |
| **Manually maintaining `session_handoff.md`** | Drifts; the hook automates this | Delete it. Use `wiki/wiki/hot.md` (auto-updated). |
| **Putting skills/agents/commands inside `wiki/`** | Mixes machinery with content; breaks Obsidian discoverability | Keep `wiki/` for content only. All machinery in `.claude/` and `.codex/`. |
| **Frontend work in this workflow** | It's not designed for it | Use a different toolkit |

---

## 12. Customizing

### Adding a project skill

```
project/.claude/skills/<skill-name>/SKILL.md
```

See `project-template/.claude/skills/README.md` for format. The `skill-creator` plugin (global) has scaffolding helpers — ask Claude to "create a new skill for <purpose>" and it'll prompt you through it.

### Adding a project rule

```
project/.claude/rules/<domain>.md
```

Rules load every session. See `project-template/.claude/rules/README.md` for sizing guidance (keep total under ~200 lines across all rule files).

### Adding a slash command

```
project/.claude/commands/<command>.md
```

Format is markdown with YAML frontmatter:

```markdown
---
description: One-line description shown in /help
---

Instructions for Claude...
```

### Tuning the Codex sandbox

```
project/.codex/rules/default.rules
```

Add allow/deny rules for commands Codex should/shouldn't run without prompting. Format:

```
prefix_rule(pattern=["your-command", "sub-arg"], decision="allow")
```

### Adding a project Codex skill

```
project/.codex/skills/<skill-name>/SKILL.md
```

Same Agent Skills format as Claude — see `project-template/.codex/skills/README.md`.

### Wiki customization

The 5 wiki skills (`wiki`, `wiki-ingest`, `wiki-query`, `wiki-lint`, `save`) live in `.claude/skills/` (and `wiki-query`, `save` are mirrored in `.codex/skills/`). Edit them in place — they're just markdown with frontmatter. To add new wiki skills, follow the same format and drop them in the same folder.

The wiki's content (vault) lives in `wiki/`. Distilled pages: `wiki/wiki/`. Sources: `wiki/.raw/`. Templates: `wiki/_templates/`. Obsidian config: `wiki/.obsidian/`. The vault contains no machinery — that all lives in `.claude/` and `.codex/`.

---

## 13. Updating

```bash
cd ~/code/claude-codex-workflow
git pull
bash global/install.sh          # idempotent; overwrites files it owns, backs them up first
```

**For project-template changes**: `init-project.sh` never overwrites existing project files without asking. To pull new template changes into an existing project, diff manually:

```bash
diff -r project-template/.claude/ /your/project/.claude/
```

Copy in whatever you want.

---

## 14. Troubleshooting

**Global install ran but Claude doesn't seem to have the new config.**
- Check `~/.claude/CLAUDE.md` contains "BUILD mode".
- Restart Claude Code.
- Run `/help` and confirm no errors on startup.

**Codex doesn't load `critic` or the other skills.**
- Check `~/.codex/agents/critic.toml` and `~/.codex/skills/<name>/SKILL.md` exist.
- Codex may need a restart to discover new skills.
- For project-level wiki skills (`wiki-query`, `save`), check `<project>/.codex/skills/` exists and contains them.

**Wiki's `hot.md` isn't auto-updating at session end.**
- Check `.claude/hooks/hooks.json` exists in the project.
- Check the `Stop` hook path is correct.
- Check hooks are enabled: `/hooks` inside Claude.
- Manual fallback: `/handoff`.

**`SessionStart` hook errors on `Permission denied`.**
- Run: `chmod +x .claude/hooks/*.sh`.

**Obsidian opens but shows broken links or missing canvas files.**
- `init-project.sh` should have removed the upstream workspace.json. If Obsidian is pointing at a stale `Wiki Map.canvas`, close it and delete `wiki/.obsidian/workspace.json` — Obsidian recreates it.

**`graphify` command not found after install.**
- On macOS with pipx: `pipx ensurepath`, then restart your shell.
- On Linux: check `~/.local/bin` is in `$PATH`.
- On Windows: check `%APPDATA%\Python\PythonXY\Scripts` is in PATH.

**Auto-format hook (`format-on-edit.sh`) isn't formatting my files.**
- The hook silently no-ops if the formatter isn't installed. Check with e.g. `which ruff`, `which prettier`.
- Run the formatter manually once to confirm it works.
- The hook has a 8-second timeout; very slow formatters may be cut off.

**Claude started reading `wiki/.raw/` files even though `wiki/wiki/` pages exist.**
- The read-order discipline depends on `CLAUDE.md` being loaded. Confirm `.claude/CLAUDE.md` explicitly describes the read order.
- Remind Claude mid-session: "Use the wiki read order — `wiki/wiki/hot.md` first, `wiki/.raw/` is last resort."
- If this happens repeatedly, the wiki may genuinely be missing content. Run `lint the wiki`.

**Install script says "no existing files were overwritten" but I have an old `~/.claude/CLAUDE.md`.**
- That means the install already overwrote it in a previous run. Your old CLAUDE.md is in `~/.claude-codex/backups/<timestamp>/`.

**Teammate pushed changes to the wiki and mine are different.**
- The wiki is committed to git. Handle merge conflicts like any other markdown file. For `hot.md` specifically, just take the latest — it's session-specific state.

---

## Attribution

- Wiki vault is derived from [AgriciDaniel/claude-obsidian](https://github.com/AgriciDaniel/claude-obsidian) (MIT), stripped of frontend/canvas/research extras.
- Karpathy LLM Wiki pattern: [gist.github.com/karpathy/442a6bf555914893e9891c11519de94f](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f).
- Graphify by [safishamsi/graphify](https://github.com/safishamsi/graphify) (referenced as an external tool, not bundled).
- Superpowers plugin and related workflow patterns from the Claude Code plugin ecosystem.

## License

MIT. See `LICENSE`.
