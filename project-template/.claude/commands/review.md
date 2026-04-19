---
description: Save the current diff for review by Codex. Output goes to docs/reviews/, ready to hand to Codex's critic agent.
---

1. Run `git diff` to capture all unstaged + staged changes.
2. Generate a topic name based on the changes (terse, kebab-case, e.g. `cohort-stage-validation`).
3. Today's date is `<YYYY-MM-DD>`.
4. Write to `docs/reviews/<YYYY-MM-DD>-<topic>.md` with this structure:
   ```
   # Review request: <topic>

   **Date:** <YYYY-MM-DD>
   **Branch:** <git branch>
   **Files changed:** <count>

   ## Summary
   <1-3 sentences: what this change does and why>

   ## Diff
   ```diff
   <full git diff>
   ```

   ## Open questions for review
   - <anything you're uncertain about>
   ```
5. Tell the user:
   > "Saved to `docs/reviews/<YYYY-MM-DD>-<topic>.md`. Open Codex in this project and ask the critic agent to review it."

Do not modify the code based on this command. This command only stages a review.
