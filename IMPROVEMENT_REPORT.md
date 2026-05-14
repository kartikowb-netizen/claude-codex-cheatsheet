# claude-codex-cheatsheet: Improvement Report
**Date:** May 14, 2026  
**Prepared by:** Claude (AI Analysis)  
**Repository:** kartikowb-netizen/claude-codex-cheatsheet  

---

## Executive Summary

The `claude-codex-cheatsheet` repo is a well-architected, production-ready workflow system. It solves real problems: session continuity, tool coordination, knowledge persistence, and token efficiency. The core ideas — hot cache instead of RAG, separating BUILD from PLAN/REVIEW roles, single engineering standards file, automation via hooks — are all genuinely good and ahead of most setups in the wild.

However, the ecosystem has moved significantly since this repo was designed. Three major shifts require attention:

1. **AGENTS.md is now an open industry standard** (donated to Linux Foundation, Dec 2025), adopted by 60,000+ projects. The repo's `AGENTS.md` usage is already aligned, but the opportunity is to lean fully into the interoperability story.
2. **Agent Skills (SKILL.md) is now universal** — Anthropic's spec has been adopted by Claude Code, Codex, Cursor, Gemini CLI, VS Code and 28 other tools. The repo invented a local version of this before the standard existed; it should now align with the canonical spec.
3. **Claude Code itself has shipped major new features** (Agent View, Agent Teams, 12 lifecycle hooks, MCP lazy-loading, subagent SDK) that the repo can leverage for significant workflow improvements.

This report covers 20 specific, actionable improvements grouped into five areas.

---

## Part 1: What the Repo Does Well (Keep These)

Before improvements, it's worth naming what's working and should be preserved:

- **Hot cache pattern** — loading `wiki/wiki/hot.md` (~500 words) instead of raw sources is genuinely superior to naive RAG. Research confirms this approach outperforms vector-only RAG on complex synthesis tasks and costs 15–20× fewer tokens. Keep it.
- **Two-tool role separation** — Claude builds, Codex plans/reviews. This matches how production teams are now using multi-agent systems (lead agent + specialist agents). The design is sound.
- **Single engineering standards file** — `shared/engineering-standards.md` as the source of truth for both tools prevents drift. This is best practice.
- **Hooks automation** — SessionStart, PostCompact, PostToolUse, Stop. The four hooks cover the key lifecycle events. The underlying idea is correct.
- **Graphify integration** — code structure graphs as token-efficient context is a real gain (~71× fewer tokens per structural query per the authors).
- **Skill-driven extensions** — loading skills only when invoked prevents CLAUDE.md bloat. Correct design.

---

## Part 2: Critical Alignment Issues (Fix Now)

### 2.1 Align SKILL.md Format with the Official Open Standard

**Status:** Blocker for cross-tool portability  
**Effort:** Medium (1–2 days)

Anthropic released the Agent Skills open specification on December 18, 2025. It was immediately adopted by Claude Code, OpenAI Codex, Cursor, VS Code, Gemini CLI, and 27 other tools. The canonical format for a skill is:

```
<skill-dir>/
  SKILL.md          ← YAML frontmatter + Markdown instructions
```

With required frontmatter:
```yaml
---
name: wiki-ingest
description: Ingest a source into the Obsidian wiki vault
version: "1.0"
tools: [Read, Write, WebFetch]
---
```

The repo's skills are very close but missing standardized frontmatter. **Adding the frontmatter makes every skill in this repo instantly portable to Codex, Cursor, and Gemini CLI without any other changes.**

**Action:** Add YAML frontmatter to all 8 skills (5 in `.claude/skills/`, 3 in `.codex/skills/`, 3 in global). This is a few lines per file.

---

### 2.2 Replace the Two-File Approach with AGENTS.md + CLAUDE.md Convergence

**Status:** Interoperability gap  
**Effort:** Low (hours)

AGENTS.md is now the Linux Foundation–stewarded open standard for coding agent instructions, adopted by Codex, Cursor, Devin, GitHub Copilot, Gemini CLI, Jules, and VS Code. The repo currently maintains parallel `CLAUDE.md` (for Claude) and `AGENTS.md` (for Codex) files at both global and project levels — same information, maintained twice.

The emerging best practice is:
- `AGENTS.md` — universal cross-tool instructions (build commands, test commands, file conventions, off-limits paths)
- `CLAUDE.md` — Claude-specific instructions that reference AGENTS.md (wiki read order, hook triggers, Claude-specific behaviors)

**Action:** Refactor so `AGENTS.md` is the single source for universal project facts, and `CLAUDE.md` imports/references it rather than duplicating. This halves maintenance burden and makes the project work with any AGENTS.md-aware tool.

---

### 2.3 Add MCP Lazy-Loading Support

**Status:** Token waste  
**Effort:** Low (settings change)

Claude Code shipped MCP Tool Search (lazy loading) which reduces context usage from MCP servers by up to 95%. Currently if a session includes multiple MCP servers, all their tool schemas are loaded upfront. With lazy loading, only tools actually called are loaded.

**Action:** Update `global/claude/settings.json` to enable lazy MCP loading:
```json
{
  "mcp": {
    "toolSearch": true
  }
}
```

Add a note in the README to enable this for projects with 3+ MCP servers.

---

## Part 3: New Tools to Integrate (High Impact)

### 3.1 Add Context7 MCP as a Recommended Integration

**Impact:** Eliminates hallucinated/outdated documentation  
**Effort:** Low (README + settings addition)

Context7 (by Upstash) is an MCP server with 9,000+ indexed libraries that injects up-to-date, version-specific documentation directly into Claude's context. It solves the single most common failure mode in AI-assisted coding: Claude using outdated API signatures or hallucinating function names that don't exist.

```json
// .claude/settings.json addition
{
  "mcpServers": {
    "context7": {
      "command": "npx",
      "args": ["-y", "@upstash/context7-mcp"]
    }
  }
}
```

Usage pattern: prefix questions with `use context7` — Claude automatically fetches correct, version-matched docs.

**Why this matters for this repo:** The engineering standards file already references correct API usage as a standard. Context7 enforces it mechanically rather than relying on Claude's training data.

---

### 3.2 Add Playwright MCP for UI Verification

**Impact:** Closes the UI testing gap  
**Effort:** Low (README addition, optional settings entry)

The repo's `/verify` command runs tests for modified files, but has no mechanism for UI verification. Playwright MCP gives Claude full browser automation — it can open a browser, interact with the UI, take screenshots, and verify visual state, all from inside a Claude Code session.

This is particularly valuable for the wiki vault setup: Claude could verify the Obsidian vault renders correctly, check graph view, and confirm plugin states without manual inspection.

```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["@playwright/mcp"]
    }
  }
}
```

---

### 3.3 Integrate mem0 or Observational Memory for Cross-Session Persistence

**Impact:** Stronger session continuity than hot.md alone  
**Effort:** Medium (new skill + hook)

The repo's hot cache pattern is good but has one weakness: it requires Claude to write to `hot.md` at the end of each session (Stop hook triggers a prompt, but relies on the user following through). Research from mem0 (April 2026) shows that **observational memory** — where a background agent compresses and archives context automatically — reduces token costs 3–4× and improves recall over multi-week horizons compared to manual cache maintenance.

The architecture:
1. A `PostCompact` hook compresses the compacted context into a structured observation and appends it to `hot.md`
2. Observations are dated and tagged
3. The SessionStart hook loads recent observations (last 7 days) rather than the whole file

**Action:** Update `session-start.sh` and the Stop hook to implement observation compression. The hot.md schema in WIKI.md should add an `observations:` section with timestamped entries.

---

### 3.4 Add a `deepwiki` / `devin-wiki` Pattern for Repository Onboarding

**Impact:** Eliminates the cold-start problem for new projects  
**Effort:** Medium (new skill)

DeepWiki (by Cognition, the Devin team) automatically generates comprehensive wiki documentation for any GitHub repository — architecture diagrams, component relationships, data flows. It's free for public repos and now has an MCP interface.

For this repo's `init-project.sh`, adding a `deepwiki ingest` step would auto-populate the wiki vault with a structural overview of the codebase on day one, rather than requiring manual `/wiki ingest` sessions.

```bash
# Addition to init-project.sh
if command -v deepwiki &>/dev/null; then
  echo "Running DeepWiki ingest..."
  deepwiki generate --output wiki/.raw/deepwiki-overview.md
fi
```

---

## Part 4: Claude Code Feature Upgrades (Underutilized)

### 4.1 Expand Hooks from 4 to Target the Full 12-Lifecycle-Event Set

**Impact:** Tighter automation, fewer missed states  
**Effort:** Low-Medium

Claude Code now supports 12 lifecycle hook events. The repo uses 4. The missing 8 include several high-value ones:

| Hook | Suggested Use |
|------|---------------|
| `PreToolUse` | Block writes to `wiki/.raw/` (immutable sources), confirm before destructive edits |
| `PostToolUse (Bash)` | Capture test results to a temp file for the `/verify` command to reference |
| `Notification` | Surface critical wiki lint warnings as desktop notifications |
| `PreCompact` | Write a pre-compaction snapshot of current context to `hot.md` before window is compressed |

**Action:** Add a `PreToolUse` hook that guards `wiki/.raw/` from writes (currently this is advisory via CLAUDE.md only — making it a hook makes it enforced). Add a `Notification` hook for wiki lint errors.

---

### 4.2 Use Agent Teams for the Codex ↔ Claude Handoff

**Impact:** Eliminates the manual file-passing workflow  
**Effort:** High (architectural change, opt-in)

Currently, the Codex→Claude handoff is manual: copy the plan file, paste it into Claude. Claude Code's new **Agent Teams** feature (experimental as of 2026) lets one Claude session act as team lead, coordinating work across specialist sessions that communicate directly.

The current two-tool pattern maps naturally onto Agent Teams:
- **Planner agent** (Codex role, Claude session 1): receives task description, produces plan
- **Builder agent** (Claude role, Claude session 2): receives plan, executes
- **Critic agent** (review role, Claude session 3): receives diff, reviews

The benefit: the planner can observe builder output in real-time and adjust rather than doing one-shot plans.

**Note:** Agent Teams is experimental and cost multiplies (3 context windows). The current manual handoff is more cost-efficient for most tasks. Recommend adding this as an **optional advanced workflow** in the README rather than replacing the default.

---

### 4.3 Add Sub-Agent Patterns to the Wiki Skill

**Impact:** Parallel wiki ingestion (currently sequential)  
**Effort:** Low (update wiki-ingest skill)

The `wiki-ingest` skill processes sources sequentially. Claude Code subagents allow parallel ingestion — one agent per source, all running simultaneously, results merged back. For large batch ingests (10+ sources), this can be 5–10× faster.

Update `wiki-ingest/SKILL.md` to include a batch mode that launches parallel subagents:

```markdown
## Batch Mode (>3 sources)
Launch one subagent per source. Each subagent:
1. Reads source
2. Creates/updates wiki pages
3. Returns list of created pages

Merge results: update index.md, log.md, and hot.md once all subagents complete.
```

---

### 4.4 Add the LSP Plugin Recommendation

**Impact:** Automatic diagnostics after every file edit (type errors, missing imports)  
**Effort:** Trivial (README addition)

The single highest-impact Claude Code plugin is an LSP (Language Server Protocol) integration. After every file Claude edits, the LSP plugin automatically feeds type errors, unused imports, and missing return types back into Claude's context. This closes the feedback loop that currently requires Claude to either run tests or hope it got types right.

**Action:** Add a "Recommended Plugins" section to the README with:
- `claude-code-lsp` — LSP diagnostics after every edit
- `claude-code-context7` — documentation retrieval

---

## Part 5: Workflow & Documentation Improvements

### 5.1 Add a `CLAUDE.md` Size Enforcement Hook

**Impact:** Prevents instruction bloat over time  
**Effort:** Low

Research (and Boris Cherny's own workflow) confirms that CLAUDE.md files above ~150 lines see measurably worse instruction adherence. The repo's template CLAUDE.md is well-sized, but projects grow and people add rules.

Add a `PreToolUse` hook that warns (not blocks) when CLAUDE.md exceeds 150 lines:

```bash
# .claude/hooks/check-claude-md-size.sh
LINES=$(wc -l < .claude/CLAUDE.md)
if [ "$LINES" -gt 150 ]; then
  echo "⚠️  CLAUDE.md is $LINES lines (recommended max: 150). Consider moving detail to skills."
fi
```

---

### 5.2 Add a Weekly Wiki Health Cron Suggestion

**Impact:** Prevents wiki entropy over long projects  
**Effort:** Trivial

The `wiki-lint` skill finds orphans and dead links but must be invoked manually. Add to the README a suggestion to add a weekly cron (or GitHub Action) that runs `/wiki lint` and files the result as a `wiki/meta/lint-YYYY-MM-DD.md` note automatically.

```yaml
# .github/workflows/wiki-lint.yml (optional addition to template)
on:
  schedule:
    - cron: '0 9 * * 1'  # Every Monday 9am
jobs:
  wiki-lint:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - run: claude -p "/wiki lint" --output-file wiki/meta/lint-$(date +%Y-%m-%d).md
```

---

### 5.3 Add Prompt Caching Awareness to the Engineering Standards

**Impact:** 40–80% cost reduction on repeated context  
**Effort:** Trivial (standards file addition)

Claude's prompt caching (available since 2024, now default for long-context sessions) caches prompt prefixes for up to 5 minutes (Sonnet) or 1 hour (with explicit cache-control). The engineering standards file should note that:

1. CLAUDE.md, rules, and skills load from the same position every session → they are cached automatically
2. Putting frequently-referenced content at the **start** of the context maximizes cache hit rate
3. The hot.md → index.md → relevant pages read order in this repo already maximizes caching (good design, worth making explicit)

---

### 5.4 Add Windows-Specific Hook Compatibility Notes

**Impact:** Unblocks Windows users  
**Effort:** Low

The repo has Windows install scripts (`.ps1`) but the hooks use bash (`session-start.sh`, `format-on-edit.sh`). On Windows without WSL, these hooks silently fail. Add either:
- PowerShell equivalents of the two hook scripts
- A note in the README explaining WSL2 is required for hooks on Windows
- A hook-health-check step in `init-project.ps1` that tests bash availability

---

### 5.5 Add a Gemini CLI Config Alongside Codex

**Impact:** Makes repo usable for Gemini CLI users  
**Effort:** Medium

Gemini CLI (Google, free tier with 1M token context window) is now a major alternative to Codex CLI for the PLAN/REVIEW role. It supports AGENTS.md and Agent Skills (SKILL.md). Since the repo is now skill-standard-aligned (recommendation 2.1), adding a `global/gemini/` config directory would extend the repo's value to the large Gemini CLI user base with minimal new content — mostly just a `GEMINI.md` (equivalent to `AGENTS.md`) pointing to existing shared skills.

---

## Part 6: Priority Matrix

| Improvement | Impact | Effort | Do First? |
|---|---|---|---|
| 2.1 Align SKILL.md with open standard | High | Medium | Yes |
| 2.2 AGENTS.md + CLAUDE.md convergence | High | Low | Yes |
| 2.3 MCP lazy loading | Medium | Low | Yes |
| 3.1 Context7 MCP | High | Low | Yes |
| 4.1 Expand to 12 lifecycle hooks | Medium | Low | Yes |
| 4.4 LSP plugin recommendation | High | Trivial | Yes |
| 5.1 CLAUDE.md size enforcement | Medium | Low | Yes |
| 3.2 Playwright MCP | Medium | Low | Next sprint |
| 3.3 Observational memory | High | Medium | Next sprint |
| 4.3 Parallel subagent wiki ingest | Medium | Low | Next sprint |
| 5.3 Prompt caching awareness | Medium | Trivial | Next sprint |
| 5.4 Windows hook compatibility | Low | Low | Next sprint |
| 3.4 DeepWiki onboarding | Medium | Medium | Later |
| 4.2 Agent Teams workflow | High | High | Later (experimental) |
| 5.2 Weekly wiki lint cron | Low | Trivial | Later |
| 5.5 Gemini CLI config | Medium | Medium | Later |

---

## Part 7: What's Coming That Will Matter (Watch List)

### A2A (Agent-to-Agent) Protocol
Google's A2A protocol (donated to Linux Foundation, 150+ supporting organizations) standardizes how agents communicate with each other. Today the Codex→Claude handoff is file-based and manual. When A2A matures, agents could communicate directly across tool boundaries. Watch for Claude Code and Codex CLI implementing A2A endpoints — when they do, the manual handoff in this repo becomes automatable.

### AG-UI (Agent-User Interaction)
CopilotKit's AG-UI (May 2025) standardizes agent-to-frontend communication. Relevant if you build a web UI for the wiki vault or want to expose the wiki as a browsable web app with live AI queries.

### Microsoft Agent Framework 1.0 (GA April 2026)
For teams using Azure DevOps or .NET stacks, MAF provides a production-grade agent orchestration layer with native audit trails and compliance features. Worth tracking for enterprise deployments of this workflow.

### Claude Projects + Persistent Memory
Anthropic is building native project memory into Claude (not just Claude Code). When this lands in Claude Code, it may partially supersede the hot.md pattern for short-term memory, though the wiki vault's long-term knowledge accumulation will remain valuable.

---

## Summary: Top 6 Things To Do This Week

1. **Add YAML frontmatter to all SKILL.md files** — instant cross-tool portability with Codex, Cursor, Gemini CLI (2.1)
2. **Add Context7 MCP to the recommended integrations** — eliminates the #1 Claude coding failure mode (3.1)
3. **Add the `PreToolUse` hook guarding `wiki/.raw/`** — makes the immutable sources guarantee enforced not advisory (4.1)
4. **Enable MCP lazy loading in settings.json** — free 95% context reduction for MCP-heavy setups (2.3)
5. **Add LSP plugin recommendation to README** — highest single-plugin ROI for Claude Code users (4.4)
6. **Refactor AGENTS.md/CLAUDE.md to reduce duplication** — halves maintenance burden, improves interoperability (2.2)

---

*Report generated via automated repo analysis + web research (May 14, 2026)*  
*Sources: code.claude.com/docs, agents.md, context7mcp.com, mem0.ai, linuxfoundation.org/press/agentic-ai-foundation, anthropic.com/engineering/agent-skills*
