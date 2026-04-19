# Project Codex Skills

Skills here are **project-specific** and load on demand. Global Codex skills (`bug-analysis`, `implementation-planner`, `tradeoff-analyzer`) live at `~/.codex/skills/` and are always available.

## When to add a project Codex skill

Add a skill here when:

1. There's a recurring planning or review pattern unique to this project (e.g., "plan a new pipeline stage following our determinism contract").
2. The instructions are long enough that pasting them into the conversation each time wastes tokens.
3. There's a clear trigger phrase the user is likely to say.

For one-off planning workflows, just put the instructions in the conversation directly.

## File layout

```
.codex/skills/
└── plan-pipeline-stage/
    └── SKILL.md
```

Each skill is a directory with a `SKILL.md` file. Codex auto-discovers skills from `.codex/skills/` in the current project.

## SKILL.md format

```markdown
---
name: plan-pipeline-stage
description: Use when planning a new pipeline stage. Triggers on phrases like "new pipeline stage", "add a stage to the pipeline".
---

# Skill body...
```

The `description` is the trigger signal — make it specific. Include trigger phrases.

## Sharing with Claude

If a skill should also be available to Claude (the builder), copy it into `.claude/skills/` as well. Both tools auto-discover skills from their respective folders. Drift is rare for stable skills; for skills under active development, edit one and copy to the other when stable.
