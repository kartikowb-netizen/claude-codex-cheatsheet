---
description: Distill the current session into wiki/wiki/hot.md and append one line to wiki/wiki/log.md. Run before closing if the Stop hook reminded you.
---

Update the project's session memory:

1. Read the current conversation. Identify:
   - What we worked on
   - Decisions made and their rationale (especially any that surprised the user or me)
   - Files modified
   - Open questions or blockers
   - The single most important next step

2. Overwrite `wiki/wiki/hot.md` with a fresh ~500-word summary structured as:
   ```
   # Hot Cache — <YYYY-MM-DD HH:MM>

   ## What we worked on
   <1-3 sentences>

   ## Decisions made this session
   - <decision>: <why> [<reversal condition if applicable>]

   ## Files touched
   - <path>: <what changed>

   ## Open questions / blockers
   - <question>: <why it matters / what would resolve it>

   ## Next step
   <one concrete action>
   ```

3. Append a single line to `wiki/wiki/log.md`:
   ```
   <YYYY-MM-DD HH:MM> — <one-line summary of what changed>
   ```

4. Confirm to the user: "Updated wiki/wiki/hot.md (~N words). Logged to wiki/wiki/log.md."

Keep it terse. The hot cache is read at every session start — long is worse than short.
