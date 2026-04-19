---
description: Run tests for files modified since the last commit. Report pass/fail counts before declaring work done.
---

1. Run `git status --porcelain` to find modified and new files.
2. For each modified source file, find the corresponding test file (same basename with `test_` prefix or `.test.` infix, in the conventional test location for this project's stack).
3. Run those tests. If the project has fast unit tests + slow integration tests, run unit tests first.
4. If any test fails, do not declare the work done. Report the failure, identify the cause, fix, and re-run.
5. After all relevant tests pass, run the full test suite (or the broadest fast subset) to catch regressions in unrelated areas.
6. Report: `<N total / N passed / N failed>` and the names of any failures.

Lint and type-check are not substitutes for running tests.
