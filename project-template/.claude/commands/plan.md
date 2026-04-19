---
description: Outline an implementation plan before writing code. Use for any task touching 3+ files or with non-obvious tradeoffs.
---

Before writing any code:

1. Restate the task in your own words.
2. List every file you expect to touch (CREATE / MODIFY / DELETE).
3. Identify dependencies between steps (what must happen before what).
4. Note any decisions you'd make along the way that aren't obvious from the request — surface those before guessing.
5. Ask the user one clarifying question if anything is ambiguous. Only one. Wait for the answer.
6. After confirmation, execute the plan.

If the work is large enough that the user might want a Codex critic review first, save the plan to `docs/plans/<YYYY-MM-DD>-<topic>.md` and tell the user: "Plan saved. Bring this to Codex and run `/critic` against it before I execute."
