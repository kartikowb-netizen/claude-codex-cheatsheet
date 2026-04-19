# Project Skills

Skills are domain knowledge or workflows that load **on demand** rather than every session. Use them for things that come up repeatedly but not every task.

## When to add a skill

A new skill belongs here when:

1. The same workflow comes up across many sessions (e.g., "create a new API endpoint following our patterns").
2. The instructions are too long (>30 lines) to live in `.claude/rules/` as an always-on rule.
3. There's a clear trigger phrase that signals when to load it.

If it's a one-off, just put it in the conversation. Don't pre-stage everything.

## File layout

```
.claude/skills/
├── new-api-endpoint/
│   └── SKILL.md
├── new-migration/
│   └── SKILL.md
└── debug-pipeline-failure/
    └── SKILL.md
```

Each skill is a directory with a `SKILL.md` file. Supporting files (scripts, references, examples) go in the same directory.

## SKILL.md format

```markdown
---
name: new-api-endpoint
description: Use when creating a new API endpoint. Triggers on phrases like "new endpoint", "add an API for", "expose X".
---

# Skill body...
```

The `description` field is what Claude reads to decide whether the skill is relevant — make it specific. Include trigger phrases.

## Reference

The `skill-creator` plugin (enabled globally) has scaffolding helpers. Run it inside Claude with the request to "create a new skill" to get a guided setup.
