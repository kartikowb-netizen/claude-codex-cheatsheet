# Global Config

Contents of this folder are installed into `~/.claude/`, `~/.codex/`, and `~/.claude-codex/` by `install.sh` / `install.ps1`.

## Layout

```
global/
├── install.sh, install.ps1          ← run once per machine
├── uninstall.sh, uninstall.ps1      ← removes only files this repo owns
│
├── claude/                          ← copied into ~/.claude/
│   ├── CLAUDE.md                    ← "BUILD mode" role, interaction prefs, session protocol
│   ├── settings.json                ← permissions, plugins, effortLevel
│   ├── agents/
│   │   └── document-agent.md        ← full-codebase documentation agent
│   └── skills/
│       └── commit/
│           └── SKILL.md             ← granular git commit strategy
│
└── codex/                           ← copied into ~/.codex/
    ├── AGENTS.md                    ← "PLAN/REVIEW mode" role, output conventions
    ├── config.toml                  ← personality, model, plugins, project trust
    ├── agents/
    │   └── critic.toml              ← adversarial plan reviewer
    └── skills/
        ├── bug-analysis/            ← 6-phase structured bug diagnosis
        ├── implementation-planner/  ← precise plan format that critic expects
        └── tradeoff-analyzer/       ← 8-phase decision hygiene with Decision Record output
```

The canonical engineering standards file is at `../shared/engineering-standards.md` and gets installed to `~/.claude-codex/engineering-standards.md`. Both global configs reference it by that path.

## What the install script does

1. Backs up any files it's about to overwrite to `~/.claude-codex/backups/<timestamp>/`.
2. Copies `shared/engineering-standards.md` → `~/.claude-codex/engineering-standards.md`.
3. Copies each file in `claude/` → the corresponding path under `~/.claude/`.
4. Copies each file in `codex/` → the corresponding path under `~/.codex/`.
5. **Never touches user data**: `sessions/`, `history.jsonl`, `plans/`, `projects/`, `auth.json`, sqlite logs, caches — all preserved.
6. Prints next steps (enable plugins, verify modes).

Idempotent. Safe to re-run after `git pull`.

## Modifying the global config

- Edit files here in the repo.
- `git pull` on a teammate's machine + re-run `install.sh` installs the new version for them.
- The old version is backed up before being overwritten.

## Plugin list

`settings.json` enables these Claude Code plugins:

- `superpowers` (brainstorming, planning, TDD, debugging, code review)
- `claude-md-management` (CLAUDE.md hygiene)
- `skill-creator` (scaffolding for new skills)
- `pyright-lsp` (Python language intelligence)
- `typescript-lsp` (TypeScript language intelligence)
- `semgrep` (static security analysis)
- `claude-code-setup` (Claude Code's own meta-plugin)

Plugins we do NOT enable (intentional):
- `coderabbit` — overlaps with Codex's review role
- `frontend-design`, `ui-ux-pro-max-skill` — frontend
- `code-simplifier` — noisy auto-triggers

## Sizing

The global config is intentionally minimal. Bigger global = more context consumed every session = worse instruction-following for everything. If you find yourself wanting to add a rule globally, ask: would this be better as a skill (loaded on demand) or a project rule (scoped)?

Rough budget: `~/.claude/CLAUDE.md` + `~/.codex/AGENTS.md` combined should stay under ~120 lines. Content moves to `~/.claude-codex/engineering-standards.md` (also always-on but just once, single source) and skills (loaded on demand) if needed.
