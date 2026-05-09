# Claude-Codex Cheatsheet — Improvement Analysis & Recommendations
**Prepared:** May 9, 2026
**For:** kartik.goklani@gmail.com

---

## Executive Summary

The repo is a well-designed, opinionated workflow automation setup that:
- Routes Claude Code to BUILD mode and Codex CLI to PLAN/REVIEW mode
- Uses an Obsidian-backed Karpathy-style LLM wiki for session memory and knowledge accumulation
- Maintains canonical engineering standards shared across both tools
- Automates session handoff via hooks (SessionStart, Stop, PostCompact, PostToolUse)
- Integrates Graphify for codebase structural understanding

The setup is thoughtfully structured and solves real pain points: context window pollution, session drift, planning/execution role confusion. Below are prioritized recommendations grouped by theme.

---

## Section 1: MCP (Model Context Protocol) — The Biggest Gap

MCP is the most impactful thing missing from this setup. The repo's `wiki/references/mcp-setup.md` exists as a reference but no MCP servers are actually wired up in `settings.json` or any project template.

MCP servers extend Claude Code with direct tool access to external systems — without burning context on manual reads. This is a fundamental upgrade to the architecture.

### High-impact MCP servers to add:

1. **`mcp/filesystem`** — Already available natively. Reduces token cost for structured file reads. Add to project `settings.json`.

2. **`github` MCP** — Direct PR/issue access from within the Claude session. Codex's critic role would benefit enormously: instead of "bring the diff back to Codex," Claude can push a review directly as a PR comment.

3. **`context7`** — Library documentation server by Upstash. When Claude needs to check how to use a third-party API (FastAPI, SQLAlchemy, etc.), Context7 delivers accurate, version-pinned docs directly into context. Major token savings vs. pasting docs manually.

4. **`postgres`/`supabase` MCP** — Direct DB query access during planning. This eliminates the #1 friction in Codex planning: "verify schema against the live system." Codex can just query it.

5. **`brave-search` or `exa` MCP** — Gives Claude/Codex web search without leaving the workflow. Useful when the wiki doesn't have coverage of an unfamiliar API or library pattern.

### Recommended actions:
- Add a `global/mcp-servers.json` template documenting recommended MCP server configurations
- Add MCP server setup section to `project-template/init-project.sh`
- Add `mcp` section to the global `settings.json` with commented-out server configs
- Update `wiki/references/mcp-setup.md` from a static reference to an active setup guide

---

## Section 2: Claude Code Sub-Agents — Multi-Agent Opportunities

The wiki-ingest and wiki-lint agents are good but the Claude Agent SDK supports much richer parallel agent patterns that this repo underutilizes.

### New agents to add:

1. **`security-agent`** — Triggered automatically via PostToolUse on files touching auth, DB access, or HTTP handling. Runs semgrep + OWASP checks in parallel. Currently semgrep is in `enabledPlugins` but there's no automatic trigger — it only runs if Claude chooses to.

2. **`test-coverage-agent`** — After implementation completes, spawns a sub-agent that analyzes whether the test suite covers every branch in modified files. Goes beyond just "tests pass" to "tests are meaningful."

3. **`dependency-audit-agent`** — Fires on PostToolUse(Write) when `requirements.txt`, `package.json`, or `pyproject.toml` is modified. Checks for known CVEs and outdated pinned versions.

4. **`pr-description-agent`** — On `/review` command, auto-generates a PR description from the diff + wiki context. The current `/review` just saves the diff to `docs/reviews/`. The agent could also push a draft PR description to GitHub (via the GitHub MCP).

### The bigger opportunity: Cross-tool handoff automation

Currently handing a plan from Codex to Claude is manual — you copy the file path. With the Agent SDK, a bridge agent could:
- Watch `docs/plans/` for new `*.md` files
- Validate the plan against the critic schema
- Auto-invoke Claude with the plan path

This turns the 6-step manual loop (described in section 6 of the README) into a 2-step user-supervised loop.

---

## Section 3: The Karpathy Wiki — Structural Improvements

The wiki system is the repo's strongest innovation. These improvements sharpen it:

### 3.1 Structured hot.md schema

The current `hot.md` is free-form text (~500 words). Making it YAML-frontmatter-structured enables programmatic queries and better hook parsing:

```yaml
---
last_updated: 2026-05-09
session_count: 47
active_branch: feat/rate-limiter
open_questions: 2
---
## What we worked on
...
## Decisions made
...
## Files touched
...
## Open questions
...
## Next step
...
```

The Stop hook already asks Claude to use these exact sections — formalizing them in frontmatter enables `session-start.sh` to do smarter things (e.g., only surface open questions if count > 0).

### 3.2 Knowledge decay markers

Wiki pages can go stale. Facts written about a library API in version 1.x are wrong in 2.x. Add a `stale_after` frontmatter field:

```yaml
---
stale_after: 2026-08-01
source: docs/plans/2026-04-18-rate-limiter.md
---
```

Then wire `wiki-lint` to flag pages past their `stale_after` date. The wiki accumulates knowledge but currently has no mechanism to detect outdated content.

### 3.3 Automatic concept linking detection

The Excalidraw plugin is bundled but underspecified. Add a `wiki-graph` skill that:
- Scans concept pages for terms that match other concept page titles
- Inserts missing wikilinks automatically (or flags them for review)
- Generates an Excalidraw canvas showing concept relationship clusters
- Flags "orphan concepts" — terms that appear in code comments or source docs but don't have wiki pages

### 3.4 Cross-project wiki federation

The current setup is per-project. Teams working on related projects (monorepo, microservices suite) have no way to share wiki knowledge. A `~/.claude-codex/shared-wiki/` directory that both tools read before project-specific content would solve this. The read order in `CLAUDE.md` and `AGENTS.md` would insert it between the global engineering standards and the project wiki.

---

## Section 4: Engineering Standards — Gaps

The 17-section engineering standards are solid but missing three important areas:

### 4.1 Observability / OpenTelemetry

No standards for distributed tracing or structured observability beyond logging. Add:
- Trace IDs carried through inter-service calls (extends the existing correlation ID logging rule)
- OpenTelemetry as the default instrumentation standard for new services
- Span naming conventions consistent with the naming standards in section 8
- Alerting hygiene: alert on symptoms, not causes

### 4.2 AI/ML integration patterns

Backends increasingly include LLM integrations. Standards needed for:
- Prompt versioning — prompts are code, commit them as versioned artifacts
- Fallback behavior when AI calls fail or are slow (circuit breakers apply)
- Non-determinism handling in tests — mock LLM responses, never call live APIs in unit tests
- Token budget discipline — treat token cost as a resource constraint, document it in config

### 4.3 Contract testing

The API Design section mandates versioning and response envelopes but doesn't address:
- Consumer-driven contract tests (Pact) for services with multiple consumers
- OpenAPI schema linting as part of CI (no "spec drift")
- Breaking-change detection in CI pipelines

---

## Section 5: Hooks — Underutilized Lifecycle Events

Current hooks cover 4 events well. Three gaps:

### 5.1 PreToolUse safety hook for dangerous operations

Before any `Bash(git push:*)`, `Bash(docker:*)`, or database migration command, a pre-flight check should:
- Confirm the current branch matches what's expected
- Check that the last test run in this session passed
- Warn if the operation is destructive (e.g., `--force`, `DROP TABLE`)

This is especially important because the current `settings.json` denies `git push --force` but there's no hook to warn before a legitimate `git push` when tests haven't been run yet.

### 5.2 PostToolUse(Bash) test result capture

Currently test results are reported verbally in the conversation. A PostToolUse hook on pytest/npm test invocations could:
- Parse test output (exit code, pass/fail counts)
- Append a structured one-liner to `wiki/wiki/log.md`
- Track test pass rate over time (useful for the wiki-lint dashboard)

### 5.3 Session length / context health warning

Add a Stop hook condition that fires when Claude's context is estimated to be >70% full, suggesting `/handoff` + `/clear` before quality degrades. The existing Stop hook only checks whether wiki was modified — not whether the session has been running too long.

---

## Section 6: Codex CLI — Plan-to-Claude Bridge Improvements

The manual copy-paste between Codex and Claude is the workflow's biggest usability friction. Three targeted improvements:

### 6.1 Plan schema validation script

A `bin/validate-plan.py` (or shell script) that checks a `docs/plans/*.md` against the implementation-planner output schema before handing it to Claude. This catches underspecified tasks, missing acceptance criteria, and dependency ordering errors before they reach the execution phase. Currently the critic catches these but only if the user explicitly runs it.

### 6.2 Structured critic output (JSON block)

The critic agent produces well-formatted markdown findings. Adding a JSON summary block at the end of each critic output:

```json
{
  "severity": "BLOCKING",
  "findings_count": 4,
  "blocking_tasks": [3, 7],
  "plan_file": "docs/plans/2026-04-18-rate-limiter.md"
}
```

This enables:
- Auto-filing findings as GitHub Issues (via GitHub MCP)
- Automated plan status tracking in the wiki dashboard
- Future automation of the Codex→Claude handoff gate

### 6.3 Task traceability: plan → commit → test

Add a convention where each implementation task gets a unique ID (`TASK-001`), and Claude Code tags commits and test names with that ID. Commits become: `feat(rate-limiter): implement token bucket per user [TASK-003]`. Tests become: `test_rate_limiter_per_user_TASK_003`. This creates an auditable trace from plan to code to test that the critic can verify on the next review pass.

---

## Section 7: Compatibility with Other AI Coding Tools

The repo is opinionated about Claude Code + Codex. Many teams use Cursor or Windsurf alongside it. Adding compatibility artifacts costs little but expands the audience significantly.

### Add to the project template:
- **`.cursor/rules/`** — Mirror the project CLAUDE.md in Cursor's new rules format (Cursor 0.43+ supports rule inheritance from `.cursor/rules/*.mdc`)
- **`.windsurfrules`** — Windsurf's equivalent
- A note in the README explaining the multi-editor setup (Claude Code for execution, Cursor for navigation/review)

This doesn't change the core workflow. Engineers who use Cursor for code browsing get the same project context in both tools.

---

## Section 8: Quick Wins (Low Effort, High Value)

1. **Add `uv` and `uvx` to the permission allow list** — `uv` is now the standard Python package manager (10-100x faster than pip). The allow list has `pytest` and `ruff` but not `uv run`, `uv sync`, `uv pip install`. Add: `"Bash(uv:*)"`, `"Bash(uvx:*)"`.

2. **Add `bun` and `pnpm` to the allow list** — Bun and pnpm are common in modern JS projects. Current list has npm but not `bun test`, `bun install`, `pnpm run`.

3. **Add `cargo` for Rust projects** — The workflow claims language-agnosticism but the allow list is Python/JS-centric. Add `"Bash(cargo test:*)"`, `"Bash(cargo check:*)"`, `"Bash(cargo clippy:*)"`.

4. **Add Biome support to `format-on-edit.sh`** — Biome has replaced prettier+eslint in many JS/TS projects and runs ~35x faster. The current hook checks for `prettier` and `eslint` but not `biome format`.

5. **`wiki/wiki/meta/dashboard.base` auto-update** — The dashboard.base file exists but is static. The wiki-lint skill should write computed Dataview query results into it: orphan count, stale page count, source coverage ratio, last ingest date.

6. **`ANTHROPIC_MODEL` env var override in settings** — The `advisorModel: opus` is hardcoded in `settings.json`. In CI environments or cost-constrained contexts, allow an env var to override it without editing the file.

7. **Add `Bash(gh:*)` to allow list** — The GitHub CLI is commonly used alongside git. The allow list has git commands but not `gh pr view`, `gh issue list`, etc.

---

## Section 9: Graphify Integration — Gaps

Graphify is referenced extensively but the integration is shallower than it appears:

1. **Cold-start problem** — `graphify-out/` is gitignored so every new teammate starts without a graph. Add a `graphify.yml` CI job that builds and caches the graph as a CI artifact (not committed). New teammates download it on `init-project`.

2. **Missing Codex PreToolUse hook** — The README says "graphify install --platform codex" installs a PreToolUse hook for Codex. But `.codex/` in the project template has no `hooks.json`. Either ship the hook or remove the claim from the README.

3. **`/graphify-report` slash command** — Add a `.claude/commands/graphify-report.md` that summarizes the current graph's god-nodes and high-coupling hotspots in the conversation, without requiring the user to open the HTML file.

4. **Graphify in wiki-ingest** — When ingesting a source into the wiki, check if `graphify-out/graph.json` has entities matching terms in the source. If so, auto-add a wikilink to the corresponding concept page. Closes the loop between code structure and knowledge structure.

---

## Section 10: Emerging Tools & Frameworks to Watch

### 10.1 Amp by Sourcegraph
A new coding agent framework built on top of Claude that specializes in large codebase understanding via semantic indexing. Complementary to (and potentially more powerful than) Graphify for large codebases. Worth monitoring — if Amp's indexing outperforms Graphify, the dependency should be re-evaluated.

### 10.2 OpenAI Codex v2 (cloud-based)
OpenAI is rebuilding Codex as a cloud-hosted coding agent. If the local Codex CLI is deprecated in favor of the cloud agent, the PLAN/REVIEW mode workflow will need migration. The `~/.codex/` config structure may change significantly. Monitor OpenAI's deprecation notices actively.

### 10.3 Google Jules
Google's async coding agent (similar to GitHub Copilot Workspace). It accepts a task description, checks out a branch, and returns with a diff. The plan-first methodology in this repo translates well to Jules' input format. Worth adding a "Jules-compatible plan export" option to the implementation-planner skill.

### 10.4 LangGraph for orchestration
If the manual Codex→Claude handoff remains too friction-heavy, LangGraph could automate the planning→execution loop. The `.claude/` and `.codex/` skill files are structurally very similar to LangGraph nodes. A thin orchestration layer managing state transitions (plan → critic review → approved → execute → test → commit) would turn this into a fully automated pipeline for simple tasks, with human checkpoints at BLOCKING critic findings.

### 10.5 Zed's AI-native editing
Zed (Rust-based editor) has deep AI integration and is gaining traction. It supports Claude natively and its "agentic edit" mode is conceptually similar to Claude Code. As Zed matures, adding Zed project configuration support alongside the Cursor/Windsurf compatibility layer would be worthwhile.

---

## Prioritized Action Plan

| Priority | Change | Effort | Impact |
|---|---|---|---|
| P0 | Add MCP server templates (GitHub, Context7, filesystem, postgres) | Medium | Very High |
| P0 | PreToolUse safety hook for git push / DB migrations | Low | High |
| P1 | Structured hot.md YAML frontmatter schema | Low | High |
| P1 | Add uv, bun, pnpm, cargo, gh to allow lists | Very Low | Medium |
| P1 | Ship Codex PreToolUse graphify hook in project template | Low | Medium |
| P1 | Knowledge decay markers + wiki-lint stale detection | Medium | High |
| P2 | Cross-project shared wiki at ~/.claude-codex/ | Medium | High |
| P2 | Plan schema validation script (bin/validate-plan.py) | Medium | Medium |
| P2 | .cursor/rules/ + .windsurfrules compatibility layer | Low | Medium |
| P2 | Biome + uv support in format-on-edit.sh | Low | Medium |
| P2 | /graphify-report slash command | Low | Medium |
| P3 | Observability + AI/ML sections in engineering standards | Medium | Medium |
| P3 | security-agent + dependency-audit-agent sub-agents | High | High |
| P3 | Structured JSON block in critic output | High | Medium |
| P3 | Task traceability convention (TASK-NNN in commits/tests) | Low | High |
| P3 | CI job for graphify graph build + cache | Medium | Medium |

---

## Closing Thoughts

The core architecture of this repo is sound. The BUILD/PLAN separation, the wiki compounding across sessions, and the engineering standards as a single canonical source are all strong design decisions that hold up well.

The biggest leverage points for improvement are:
1. **MCP** — the gap between "Claude reads files" and "Claude queries live systems directly" is enormous for planning quality
2. **Cross-tool automation** — reducing the manual handoff steps while keeping human oversight
3. **Wiki evolution** — adding structure and decay awareness to prevent the knowledge base from going stale

The repo is well-positioned to stay relevant as the AI coding ecosystem matures. The modular skill/agent/hook architecture means improvements can be added incrementally without breaking the existing workflow.

---
*Report generated by Claude (claude-sonnet-4-6) | May 9, 2026*
