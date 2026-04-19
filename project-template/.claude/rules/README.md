# Project Rules

Files in this folder are **always loaded** into Claude's context for this project. Use them for domain or stack rules that apply across most tasks.

## When to add a rule

A new rule belongs here when **all** of these are true:

1. It's a rule, not background information (background goes in `wiki/`).
2. It applies to most or all sessions in this project (one-off context goes in `wiki/concepts/` or directly into the conversation).
3. Removing it would cause Claude to make a mistake.
4. It is **not** already covered by `~/.claude-codex/engineering-standards.md` (no duplication).

If a "rule" is more than ~30 lines, it's probably a skill (`.claude/skills/`) rather than a rule.

## File naming

- `stack.md` — language/framework rules specific to this project's stack
- `<domain>.md` — domain-specific rules (e.g., `pipeline.md`, `auth.md`)

Match the existing pattern. If you're not sure, copy `stack.md.example` and adapt.

## Sizing

Total rules across all files in this folder should stay under ~200 lines. Beyond that, instruction-following degrades.

If rules are growing past that, look for:
- Standards that should move to `~/.claude-codex/engineering-standards.md` (universal across projects)
- Reference material that should move to `wiki/` (loaded only when relevant)
- Workflows that should become slash commands or skills (loaded only when invoked)
