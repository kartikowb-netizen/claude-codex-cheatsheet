# Claude + Codex Cheatsheet: Improvement Report
**Date:** 2026-05-19  
**Repo:** kartikowb-netizen/claude-codex-cheatsheet  
**Prepared for:** Kartik Goklani (kartik.goklani@gmail.com)

---

## Executive Summary

The `claude-codex-cheatsheet` repo is a well-architected, production-ready template for dual-tool AI engineering workflows. It correctly establishes the three-layer model (global → project → session), enforces role separation between Claude (build) and Codex (plan/review), and implements Karpathy's LLM Wiki pattern via Obsidian. The foundational design is solid and ahead of most community setups.

However, 2025–2026 has seen a rapid expansion in Claude Code capabilities, MCP ecosystem growth, and new agentic frameworks. There are **15 specific, high-value improvements** this repo can adopt — ranging from quick wins (new hook events, MCP server additions) to architectural upgrades (agent teams, Graph RAG, temporal memory).

---

## Part 1: What the Repo Does Well

Before improvements, it's worth naming what this repo gets right — because many setups in the wild don't have these fundamentals:

| Strength | Why It Matters |
|---|---|
| **Role separation (BUILD vs PLAN/REVIEW)** | Prevents context bleed; forces deliberate handoffs |
| **Three-layer architecture** | Correct scope isolation: global → project → session |
| **Single source of truth for standards** | Both tools share `shared/engineering-standards.md` |
| **Hot cache (hot.md) via hooks** | Solves the "cold start" problem; sessions begin with context |
| **Adversarial review (critic agent)** | Plans get vetted before Claude writes a line |
| **Karpathy LLM Wiki pattern** | Correct paradigm — LLM maintains wiki, not human |
| **Auto-format on edit** | PostToolUse hook eliminates "format after AI edits" tax |
| **Permission allowlist/denylist** | Defense-in-depth against destructive operations |
| **Path-scoped rules** | `stack.md.example` approach maps well to CLAUDE.md best practices |

---

## Part 2: Gap Analysis — What's Missing

### 2.1 Hook System Is Underutilizing New Events

The repo uses 4 hook events: `SessionStart`, `PostCompact`, `PostToolUse`, and `Stop`.

Claude Code now exposes **26 lifecycle hook events**. The following are immediately useful and missing:

| Missing Hook | Recommended Use |
|---|---|
| `PreToolUse` (Bash) | Block `git reset --hard`, `rm -rf`, and `sudo` at the hook level rather than just the denylist. Hook-level blocking is more reliable — exit code 2 prevents execution entirely, with an error message injected back to Claude. |
| `PreToolUse` (Edit/Write) | Before writing any file in `shared/` or `global/`, emit a warning: "You are modifying global standards — confirm this is intentional." |
| `UserPromptSubmit` | Auto-prepend "Build mode: " to every user message to reinforce role. Also useful for injecting current date/time into context. |
| `StopFailure` | If Claude's session ends abnormally, trigger an auto-save to `hot.md` with a "INCOMPLETE:" prefix so the next session knows to investigate. |
| `PreCompact` | Before context compaction, save a snapshot of the last 5 tool calls to `wiki/wiki/log.md` — ensures no work is lost during long sessions. |

**Current approach (denylist-only):**
```json
"deny": ["git --force", "git reset --hard", "sudo"]
```
**Recommended addition:**
```json
"hooks": {
  "PreToolUse": [{
    "matcher": "Bash",
    "hooks": [{"type": "command", "command": ".claude/hooks/block-destructive.sh"}]
  }]
}
```
Where `block-destructive.sh` exits 2 with a message if the command matches any destructive pattern — Claude gets an explicit error rather than a silent denylist rejection.

---

### 2.2 MCP Servers Are Not Configured

The repo's `settings.json` lists plugins but doesn't configure any MCP servers. The MCP ecosystem has grown to 10,000+ servers and several are directly relevant to this workflow:

**Tier 1: Should Add Now**

| MCP Server | Why | How |
|---|---|---|
| **Context7** (`mcp.context7.com/mcp`) | Fetches live, version-pinned documentation for 500+ libraries into context. Eliminates hallucinated API calls — one of the highest-ROI additions possible. | Add to `settings.json` mcpServers block |
| **GitHub MCP** (official) | Browse repos, search code, create/manage issues and PRs — all from within Claude Code. Eliminates copy-paste between browser and terminal for most PR workflows. | `github.com/github/mcp-server-github` |
| **Filesystem MCP** (Anthropic reference) | Safer and more explicit file access vs. raw Bash — returns structured JSON, easier to hook into. | Anthropic reference server |
| **Sequential Thinking** (Anthropic reference) | Forces step-by-step reasoning on complex multi-file changes. Add as a suggestion in `CLAUDE.md` for architectural tasks. | Anthropic reference server |

**Tier 2: For Projects That Need Them**

| MCP Server | Use Case |
|---|---|
| **Obsidian MCP** | Direct vault read/write from Claude Code with vision support; replaces the file-based wiki approach with a proper API |
| **Playwright** | Browser automation for testing web UIs |
| **PostgreSQL** | Direct DB queries during debugging |
| **Brave Search** | Web search grounding for research tasks |
| **Memory (Knowledge Graph)** | Cross-session entity/relationship graph as a complement to hot.md |

**Recommended addition to `global/claude/settings.json`:**
```json
"mcpServers": {
  "context7": {
    "type": "http",
    "url": "https://mcp.context7.com/mcp"
  },
  "sequential-thinking": {
    "type": "stdio",
    "command": "npx",
    "args": ["-y", "@modelcontextprotocol/server-sequential-thinking"]
  }
}
```

---

### 2.3 No Agent Teams Orchestration

The repo uses sub-agents within Claude sessions (wiki-ingest, wiki-lint agents) but doesn't leverage **Claude Code Agent Teams** — full parallel sessions coordinating via a shared task list, shipped in February 2026.

**Current workflow:** Human orchestrates between Claude (build) and Codex (plan/review) manually.

**Opportunity:** Build an agent team template for the standard workflow:

```
Task list (docs/tasks/current.md)
├── Architect agent    → reads task, writes plan to docs/plans/
├── Builder agent      → reads plan, writes code, updates wiki
└── Reviewer agent     → reads diff, runs critic, writes review to docs/reviews/
```

Each agent:
- Reads pending tasks from the shared list
- Marks its task `in-progress: <agent-id>` (prevents conflicts)
- Writes results back to the list when done

This eliminates the manual Codex → Claude → Codex handoff that currently requires human involvement at each transition.

**Recommended file to add:** `project-template/.claude/agents/team-orchestrator.md` defining the three-agent team and the task list schema.

---

### 2.4 Codex `config.toml` Has Wrong Model ID

The global Codex config specifies `model = "gpt-5.4"` — a model that doesn't exist. This will likely cause errors or fall back to defaults silently. The current OpenAI Codex CLI uses `codex-mini-latest` or `o4-mini` as valid model IDs. This should be corrected and documented.

---

### 2.5 No Spec-Driven Development (SDD) Template

**Spec-Driven Development** emerged as a named practice in 2025 and is now the dominant AI-assisted workflow pattern. Core idea: the spec is the artifact; code is the build output. TDD verifies implementation; SDD constrains architecture.

The repo's current planning flow is:
```
User describes feature → Codex produces plan → Claude executes
```

A spec-driven upgrade would add a spec layer before the plan:
```
User describes feature → Spec generated (WHAT + constraints) → Plan generated (HOW) → Code executed
```

**Recommended additions:**
1. `project-template/docs/specs/` directory with `SPEC_TEMPLATE.md`
2. A `/spec` slash command that generates a spec (user stories, acceptance criteria, non-goals, constraints) before `/plan` is invoked
3. The `critic` agent updated to validate plans against the spec, not just internal consistency
4. Path-scoped rule: specs in `docs/specs/` are read-only after approval

---

### 2.6 Wiki Doesn't Use Obsidian MCP or REST API for Programmatic Access

The wiki skills (wiki-ingest, wiki-query, etc.) access the vault by reading markdown files directly via the filesystem. Obsidian's Local REST API plugin and the community Obsidian MCP server both expose richer access:

- **Vision support** — read images and attachments, not just text
- **Link-graph traversal** — walk backlinks programmatically
- **Orphan detection** — query for pages with no incoming links
- **Dataview execution** — run Dataview queries and get structured results back

The current setup works but misses these capabilities. Recommended upgrade:
1. Add Obsidian Local REST API plugin setup to `wiki/bin/setup-vault.sh`
2. Add Obsidian MCP server to `settings.json`
3. Update wiki skills to prefer MCP calls over direct file reads
4. Add a `/wiki-graph` command that generates a visual graph of the most-connected concepts

---

### 2.7 Context Management Strategy Is Outdated

The repo's context strategy is: hot.md → index.md → domain indexes → individual pages → .raw/ (last resort).

This is correct but incomplete given 2025-2026 findings:

**What's missing: Graph-augmented retrieval for large codebases.**

Research (arXiv 2603.27277) shows that tree-sitter-based knowledge graphs achieve:
- 10x token reduction vs. file-by-file reading for cross-repo changes
- 2.1x fewer tool calls for structural queries

The repo mentions `graphify` as an optional integration but doesn't document it well or make it a first-class citizen. Recommendation:
1. Promote `graphify` from "optional extra" to "strongly recommended"
2. Add a `/codebase-map` command that generates a symbol dependency graph before architectural tasks
3. Document the `graphify query` workflow in the project CLAUDE.md template
4. Add `tree-sitter` as a recommended global install in `global/install.sh`

---

### 2.8 Memory Architecture Has No Cross-Session Persistence Beyond hot.md

The current memory system:
- **Within session:** hot.md loaded via SessionStart hook (good)
- **Across sessions:** hot.md persists to disk (good)
- **Across projects:** nothing

There's no mechanism for knowledge learned in Project A to inform Project B, and no structured memory for facts that aren't project-specific (e.g., "user prefers functional style in TypeScript", "user's production DB is PostgreSQL 15").

**Recommended upgrade: Add a user-level memory layer.**

Option 1 (simple): Add `~/.claude/MEMORY.md` via the existing auto-memory system (`autoMemoryEnabled: true` in global settings). Claude Code already supports this — it's just not enabled in the repo's `settings.json`.

Option 2 (structured): Add Mem0 as an MCP server for cross-project, cross-session fact storage. Mem0's hybrid (vector + graph + key-value) architecture handles all three memory types. Drop-in integration, no architectural overhaul.

Option 3 (temporal): Add Graphiti/Zep for workflows where relationships between entities evolve over time (e.g., tracking how a system's architecture has changed across sprints).

**Immediate win:** Enable `autoMemoryEnabled: true` and document what kind of facts Claude should store in MEMORY.md vs. hot.md.

| Memory Type | Store In |
|---|---|
| This session's active context | hot.md |
| Project-level facts and conventions | `.claude/CLAUDE.md` |
| User preferences (cross-project) | `~/.claude/MEMORY.md` (auto-memory) |
| Evolving relationships and temporal facts | Graphiti / Mem0 |

---

### 2.9 No Prompt Caching Configuration

The repo doesn't configure prompt caching in `settings.json`, despite this offering 90% cost reduction and 85% latency reduction on repeated long-context sessions.

For Claude Code specifically:
- The global CLAUDE.md + engineering standards + hot.md combination is loaded every session — these are ideal cache targets
- Infrequently changed project CLAUDE.md content should be in the cache prefix
- Per-task, per-file content should be in the suffix (not cached)

**Recommended addition to `global/claude/settings.json`:**
```json
"promptCaching": {
  "enabled": true,
  "strategy": "prefix"
}
```

Also document in README: the ~25KB context loaded at SessionStart (CLAUDE.md + hot.md + rules) is effectively free after the first cache hit.

---

### 2.10 Engineering Standards Are Not Tested

The `shared/engineering-standards.md` is the canonical rule source but it's a static document with no enforcement mechanism. Rules are only as good as adherence.

**Recommended additions:**
1. A `PreToolUse` hook that runs a lightweight compliance check on generated code (semgrep is already in the plugin list — wire it up)
2. A `/standards-audit` slash command that runs semgrep against the diff and reports rule violations
3. Pin the specific semgrep rules in a `shared/semgrep-rules.yaml` file so the audit is deterministic

The `PostToolUse` format-on-edit hook already does this for style; the standards audit would do it for substance.

---

### 2.11 No BMAD-Method or SDD Scaffolding for AI-Native Projects

The **BMAD-METHOD** (Breakthrough Method of Agile AI-Driven Development) is a community framework gaining traction in 2025-2026 for greenfield AI-assisted projects. It formalizes roles (Product Manager, Architect, Developer, QA) as separate agents with explicit artifacts.

The repo's role separation (Claude builds, Codex plans) maps well to BMAD's Developer and Architect roles. Adding a lightweight BMAD template as an alternative `init-project` variant would serve teams that want more formal role separation.

**Recommended:** Add `project-template-bmad/` as a variant of `project-template/` with 4 agents instead of 2 — PM agent (user stories), Architect agent (plans), Developer agent (code), QA agent (test plan). Out of scope for immediate work but worth flagging as a roadmap item.

---

### 2.12 No Boomerang Task Pattern

**Roo Code's Boomerang Tasks** (and similar patterns in Claude Code sub-agents) enable child tasks that run in isolated context windows and return summaries to the parent. This is valuable for:
- Running long wiki-ingest operations without consuming the main session's context
- Parallel execution of multiple wiki-ingest calls
- Running critic reviews in a dedicated context so review artifacts don't pollute the build context

The repo's `wiki-ingest.md` agent approximates this but doesn't formalize the parent-child return protocol.

**Recommended:** Add a `boomerang` pattern to `wiki-ingest.md` — child agent ingests one source, returns a structured summary (`{pages_created, pages_updated, entities, concepts}`) to the parent, parent aggregates results.

---

### 2.13 README Is 700+ Lines — Consider Splitting

The main README is comprehensive but 703 lines. New users report that long READMEs reduce adoption even when the content is good. The current README can be split into:

- `README.md` — 100-line overview: what it is, why it works, 5-minute quickstart
- `docs/architecture.md` — the three-layer design, philosophy, design decisions
- `docs/global-setup.md` — full global install walkthrough
- `docs/project-setup.md` — full project bootstrap walkthrough
- `docs/workflow.md` — day-to-day usage, the Claude ↔ Codex handoff cycle
- `docs/wiki-guide.md` — Obsidian vault setup and wiki operations

This also makes the docs easier to keep current — changes to the project setup don't require editing the same file as global setup.

---

### 2.14 No Windows-First Testing or Documentation

The repo has Windows PowerShell scripts (`install.ps1`, `uninstall.ps1`, `init-project.ps1`) but the README and all examples are Mac/Linux-first. Windows users hitting issues have no documented troubleshooting path.

**Recommended:** Add a `docs/windows-guide.md` covering:
- WSL2 vs. native PowerShell setup
- Obsidian on Windows vault path differences
- Known issues with hook scripts on Windows (line endings, path separators)

---

### 2.15 No Contribution or Extension Guide

The repo is structured as a template but doesn't document how to extend it. There's no guide for:
- Adding a new global skill
- Adding a new project-level hook
- Contributing a new Codex skill
- Submitting improvements back to the repo

A `CONTRIBUTING.md` and a `docs/extending.md` would lower the barrier for teams that want to fork and customize.

---

## Part 3: Priority Matrix

| # | Improvement | Effort | Impact | Do First? |
|---|---|---|---|---|
| 2.1 | New hook events (PreToolUse, StopFailure) | Low (1-2 hrs) | High | ✅ Yes |
| 2.9 | Enable prompt caching | Low (30 min) | High (cost + latency) | ✅ Yes |
| 2.8 | Enable auto-memory (`autoMemoryEnabled: true`) | Low (5 min) | Medium | ✅ Yes |
| 2.4 | Fix Codex model ID | Low (5 min) | High (prevents errors) | ✅ Yes |
| 2.2 | Add Context7 + GitHub MCP servers | Low (1 hr) | Very High | ✅ Yes |
| 2.5 | Spec-driven development template + `/spec` command | Medium (4-6 hrs) | High | Next sprint |
| 2.3 | Agent teams orchestration template | Medium (4-8 hrs) | High | Next sprint |
| 2.10 | Wire up semgrep enforcement | Medium (3-4 hrs) | Medium | Next sprint |
| 2.6 | Obsidian MCP integration for wiki | Medium (4-6 hrs) | Medium | Next sprint |
| 2.7 | Promote graphify to first-class citizen | Medium (2-4 hrs) | Medium | Next sprint |
| 2.12 | Boomerang task pattern for wiki-ingest | Medium (2-3 hrs) | Medium | Next sprint |
| 2.13 | Split README into docs/ | Low (2-3 hrs) | Medium | Next sprint |
| 2.11 | BMAD-METHOD variant template | High (1-2 days) | Medium | Roadmap |
| 2.14 | Windows guide | Low (2-3 hrs) | Low | Roadmap |
| 2.15 | Contributing guide | Low (1-2 hrs) | Low | Roadmap |

---

## Part 4: New Frameworks Worth Watching

These are not yet recommendations for immediate adoption but are worth monitoring:

| Framework / Tool | What It Does | Watch Because |
|---|---|---|
| **Kiro (AWS)** | Spec-to-code IDE with hooks, agents, steering docs | First major IDE built spec-first; may influence workflow conventions |
| **LangGraph** | Stateful directed-graph agent orchestration | Most popular Claude + multi-agent pairing; useful if workflow complexity grows |
| **Graphiti / Zep** | Temporal knowledge graph for agent memory | Superior to hot.md for long-running projects with evolving architecture decisions |
| **OpenHands** | Full dev environment agent (68k stars) | Potential replacement for Codex CLI; more capable, more opinionated |
| **Gemini CLI** | Free Google CLI agent | Competing option for plan/review role; free tier is compelling |
| **Aider architect mode** | Two-pass: frontier model plans, cheap model emits diffs | Best practice pattern worth borrowing for Codex skill design |
| **Code-Graph-RAG** | Tree-sitter AST → dependency graph → MCP | 10x token reduction for large codebases; directly applicable to graphify replacement |

---

## Part 5: Concrete Next Steps (Ordered)

1. **This week (1-2 hrs total):**
   - Fix `global/codex/config.toml` model ID (`gpt-5.4` → valid model)
   - Add `autoMemoryEnabled: true` to `global/claude/settings.json`
   - Add `promptCaching.enabled: true` to `global/claude/settings.json`
   - Add Context7 MCP server to `global/claude/settings.json`
   - Add GitHub MCP server to `global/claude/settings.json`

2. **Next sprint (1-2 days):**
   - Add `PreToolUse` Bash hook with `block-destructive.sh` script
   - Add `StopFailure` hook for abnormal-exit wiki saves
   - Add `/spec` slash command and `docs/specs/` directory to project-template
   - Update critic agent to validate plans against specs

3. **Next month:**
   - Agent teams orchestration template (3-agent: architect, builder, reviewer)
   - Obsidian MCP integration for wiki skills
   - Semgrep enforcement via `PostToolUse` hook
   - Split README into `docs/` subdirectory

4. **Roadmap:**
   - Evaluate Graphiti for temporal cross-session memory
   - BMAD-METHOD variant of `project-template`
   - Windows documentation pass

---

## Appendix: Research Sources

- [Claude Code Hooks Reference](https://code.claude.com/docs/en/hooks) — 26 lifecycle events
- [Claude Code Memory System](https://code.claude.com/docs/en/memory) — auto-memory, CLAUDE.md loading order
- [Agent Teams Docs](https://code.claude.com/docs/en/agent-teams) — parallel session coordination
- [Context7](https://github.com/upstash/context7) — live library docs in context
- [GitHub MCP Server](https://github.com/github/mcp-server-github) — official GitHub MCP
- [Spec-Driven Development - Thoughtworks](https://www.thoughtworks.com/insights/blog/agile-engineering-practices/spec-driven-development-unpacking-2025-new-engineering-practices)
- [Karpathy LLM Wiki Gist](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f) — original pattern
- [Codebase-Memory arXiv 2603.27277](https://arxiv.org/html/2603.27277v1) — Graph RAG for codebases
- [Mem0](https://github.com/mem0ai/mem0) — hybrid memory layer
- [Graphiti / Zep](https://blog.getzep.com/graphiti-knowledge-graphs-for-agents/) — temporal knowledge graphs
- [Awesome Claude Code](https://github.com/hesreallyhim/awesome-claude-code) — curated community extensions
- [Effective Context Engineering - Anthropic](https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents)

---

*Report generated 2026-05-19. Research covers Claude Code features through v2.1+, MCP ecosystem as of Q1 2026, and community frameworks through May 2026.*
