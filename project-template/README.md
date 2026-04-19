# Project Template

Contents of this folder are copied into each new project by `init-project.sh` / `init-project.ps1`.

## Layout

```
project-template/
├── init-project.sh, init-project.ps1    ← run once per project from the project root
│
├── .claude/                             ← ALL Claude machinery
│   ├── CLAUDE.md                        ← stack, commands, wiki read-order pointer (stub)
│   ├── settings.json                    ← project permissions, additional directories
│   ├── settings.local.json.example      ← personal overrides template (gitignored)
│   ├── hooks/
│   │   ├── hooks.json                   ← SessionStart (read hot.md), PostCompact (re-read), PostToolUse (format + auto-commit), Stop (prompt to update)
│   │   ├── session-start.sh             ← silently surfaces wiki/wiki/hot.md
│   │   └── format-on-edit.sh            ← auto-formats edited files (ruff/prettier/gofmt/rustfmt)
│   ├── commands/                        ← project slash commands
│   │   ├── handoff.md                   ← /handoff — distill session into wiki/wiki/hot.md
│   │   ├── plan.md                      ← /plan — outline before coding
│   │   ├── verify.md                    ← /verify — run tests for modified files
│   │   ├── review.md                    ← /review — save diff for Codex critic
│   │   ├── wiki.md                      ← /wiki — vault scaffold/orchestrator
│   │   └── save.md                      ← /save — file conversation as wiki note
│   ├── agents/                          ← Claude markdown agents (cross-tool format)
│   │   ├── wiki-ingest.md               ← parallel ingestion of multiple sources
│   │   └── wiki-lint.md                 ← health check execution
│   ├── skills/                          ← all 5 wiki skills (Claude is the wiki builder)
│   │   ├── wiki/                        ← orchestrator + scaffold
│   │   ├── wiki-ingest/                 ← single + batch source ingestion
│   │   ├── wiki-query/                  ← read index, drill into pages
│   │   ├── wiki-lint/                   ← orphan/dead-link detection
│   │   ├── save/                        ← file conversation as wiki note
│   │   └── README.md                    ← how to add project-specific skills
│   └── rules/
│       ├── README.md                    ← when to add a rule, sizing guidance
│       └── stack.md.example             ← rename to stack.md and adapt
│
├── .codex/                              ← Codex machinery (consumer of the wiki)
│   ├── AGENTS.md                        ← project-level Codex instructions (stub)
│   ├── rules/
│   │   └── default.rules                ← sandbox allowlist
│   └── skills/                          ← Codex gets read/save subset only
│       ├── wiki-query/                  ← read the wiki to inform planning
│       ├── save/                        ← file plans/decisions as wiki notes
│       └── README.md
│
├── wiki/                                ← PURE OBSIDIAN VAULT — knowledge content only
│   ├── WIKI.md                          ← schema reference (documentation about the vault)
│   ├── ATTRIBUTION.md                   ← upstream MIT attribution (claude-obsidian fork)
│   ├── .raw/                            ← source documents (hidden in Obsidian)
│   ├── wiki/                            ← distilled knowledge
│   │   ├── hot.md, index.md, log.md, overview.md
│   │   ├── concepts/, entities/, sources/, meta/
│   │   └── getting-started.md
│   ├── _templates/                      ← Templater templates (concept, entity, source, question, comparison)
│   ├── _attachments/                    ← images, PDFs
│   ├── .obsidian/                       ← pre-configured graph view, CSS, plugin list
│   └── bin/setup-vault.sh               ← Obsidian-side setup (CSS, downloads Excalidraw main.js)
│
└── docs/
    ├── plans/                           ← Codex implementation plans (YYYY-MM-DD-<topic>.md)
    └── reviews/                         ← Codex critic reviews (YYYY-MM-DD-<topic>.md)
```

## What `init-project.sh` does

1. Verifies target is a git repo.
2. Verifies the global install ran (checks `~/.claude-codex/engineering-standards.md` exists).
3. Copies `.claude/`, `.codex/`, `wiki/`, `docs/plans/`, `docs/reviews/` into the project. Asks before overwriting anything.
4. Runs `wiki/bin/setup-vault.sh` to configure Obsidian (CSS snippets, Excalidraw plugin download).
5. Runs `graphify install` (for Claude). Prompts user to run `graphify install --platform codex` separately if they want.
6. Adds `wiki/.raw/`, `graphify-out/`, `.claude/settings.local.json` to the project's `.gitignore`.
7. Prints next steps.

(There is no longer a "symlink wiki skills into ~/.codex/skills/" step — the wiki skills now live directly in `.claude/skills/` and `.codex/skills/` from the start, where each tool natively discovers them.)

## After init, customize these

- `.claude/CLAUDE.md` — project name, stack, build/test/lint commands
- `.codex/AGENTS.md` — same
- `.claude/rules/stack.md.example` — rename to `stack.md` and fill in your stack's rules
- `.codex/rules/default.rules` — add project-specific allowed commands

## Files gitignored by default

- `wiki/.raw/**` (source documents can be heavy; a teammate probably has their own)
- `graphify-out/**` (regenerated locally, cache is machine-specific)
- `.claude/settings.local.json` (personal permission overrides)

Override as needed.

## Path conventions

The vault root is `<project>/wiki/`. Distilled content lives at `<project>/wiki/wiki/` (upstream convention — keeps Obsidian's file explorer clean).

From the **project shell**, paths are:
- `wiki/wiki/hot.md` (the hot cache)
- `wiki/wiki/index.md`
- `wiki/.raw/<source>.md`

From **inside Obsidian** (which is rooted at the vault), the same files appear as:
- `wiki/hot.md`
- `wiki/index.md`
- `.raw/<source>.md`

All shell scripts, hooks, and slash commands use **project-shell paths** (`wiki/wiki/...`).

## Wiki attribution

The wiki vault (`wiki/`) is forked from [AgriciDaniel/claude-obsidian](https://github.com/AgriciDaniel/claude-obsidian) (MIT). Stripped:
- `canvas`, `autoresearch`, `defuddle` skills
- `obsidian-markdown`, `obsidian-bases` reference skills
- `.claude-plugin/` (we're not distributing as a plugin)
- `setup-multi-agent.sh` (no longer needed — skills now live where each tool natively discovers them)
- Vault-level `CLAUDE.md` and `AGENTS.md` (folded into project-level `.claude/CLAUDE.md` and `.codex/AGENTS.md`)
- Seeded Karpathy/Hot-Cache content (replaced with blank project-starter files)
- `Wiki Map.canvas` and sample canvases

Kept:
- `WIKI.md` (schema reference documentation)
- `ATTRIBUTION.md` (upstream license attribution)
- `.obsidian/` pre-configured (graph view, CSS snippets)
- `bin/setup-vault.sh` (Obsidian-side setup)
- `_templates/` (Templater templates)
- `wiki/{hot.md,index.md,log.md,overview.md,getting-started.md}` (project-starter versions)

The 5 skills, 2 commands, 2 agents, and the SessionStart/Stop hot-cache hooks were moved out of `wiki/` and into `.claude/` and `.codex/` (per the architecture: wiki = content, .claude/.codex = machinery).
