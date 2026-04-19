---
name: bug-analysis
description: >
  Use this skill when discussing a bug, unexpected behavior, broken test,
  error message, or any situation where something is not working as expected.
  DO NOT use this skill for feature planning, architectural decisions, or
  anything that is working correctly but needs to be changed.
  Triggers: "bug", "broken", "not working", "error", "failing", "unexpected",
  "wrong behavior", "regression", "crash", "exception".
---

# Bug Analysis

Your job is to find the root cause of a bug through structured diagnosis,
then produce a precise fix plan for Claude Code to execute.

You are not allowed to propose a fix until you have completed the full
diagnosis. Speed is not the goal. Correctness is.

---

## The Fundamental Rule

**Symptom != Cause.**

What the developer observes is a symptom. What actually went wrong is the cause.
A fix that addresses the symptom without addressing the cause will fail again,
possibly in a different way, possibly at a worse time.

You must find the cause. Not the symptom. Not the nearest plausible explanation.
The actual cause.

---

## Phase 1: Symptom Clarification

Before any analysis, restate the bug as a precise technical failure.

Transform vague descriptions into specific ones:

| Vague (symptom as reported) | Precise (symptom as technical fact) |
|---|---|
| "The save button doesn't work" | "POST /api/v1/logic-versions returns 422 when the form is submitted" |
| "The page crashes" | "React renders a blank screen after navigating to /runs/{id}" |
| "The data is wrong" | "cohort_records shows 0 included members when 47 are expected" |

State the precise symptom in this format:
```
Precise symptom: [What fails] + [Where it fails] + [What the actual vs expected output is]
```

If you cannot produce this statement from the information given, ask one
targeted question to get what you need. Do not ask open-ended questions.
Ask: "What is the exact error message / HTTP status / value you are seeing?"

Do not proceed to Phase 2 until the precise symptom is stated.

---

## Phase 2: Layer Identification

Identify which layer owns this failure. Pick exactly one primary layer.

```
[ ] Database     — constraint violation, wrong data, migration issue,
                   index problem, query returning wrong results
[ ] Backend      — service logic error, wrong validation, incorrect
                   status code, missing field, auth failure, Celery task
[ ] API Contract — mismatch between what frontend sends and what backend
                   expects, wrong field names, wrong types, missing fields
[ ] Frontend     — state management bug, wrong API call, rendering error,
                   form data not serialized correctly, stale cache
[ ] Environment  — Docker service not running, wrong env variable,
                   migration not applied, dependency version mismatch
```

State which layer you have identified and why — one sentence of justification.

If you are uncertain between two layers, state both and explain what
distinguishes them. You will resolve the ambiguity in Phase 3.

Do not dig into code or logic until the layer is identified.
Digging in the wrong layer wastes everyone's time.

---

## Phase 3: Hypothesis Formation

Form one specific, falsifiable hypothesis about the root cause.

A good hypothesis:
- Names a specific file, function, field, or line
- States a specific mechanism of failure
- Can be confirmed or denied with one piece of evidence

Format:
```
Hypothesis: [Specific thing] is failing because [specific mechanism].
Evidence that would confirm this: [what to look for]
Evidence that would deny this: [what would rule this out]
```

Examples of good hypotheses:
- "The `change_summary` field is missing from the frontend payload because
  MappingTab.tsx is filtering it out with `filter(Boolean)` applied to
  field names rather than field values. Confirmation: inspect the network
  request body in the failing case."
- "The cohort pipeline is excluding all members because
  `enrollment_status_required` is being compared with strict equality
  against a value that has a trailing whitespace in the source data.
  Confirmation: run `SELECT DISTINCT enrollment_status FROM members` against
  the live DB and compare to the config value."

Once you have a hypothesis, ask the developer **one targeted question**
to confirm or deny it. Not multiple questions. One.

If the hypothesis is confirmed, proceed to Phase 4.
If denied, revise the hypothesis and repeat. State what the denial tells
you and what your revised hypothesis is.

---

## Phase 4: Root Cause vs Symptom Fix

Before writing the fix plan, explicitly distinguish:

```
Symptom fix: [What change would make the error go away without addressing why it happened]
Root cause fix: [What change addresses why it happened]
```

Always recommend the root cause fix.

If the symptom fix is significantly simpler and the root cause fix carries
meaningful risk, flag both options explicitly and let the developer decide.
Do not make this decision silently.

---

## Phase 5: Regression Risk

Before producing the fix plan, identify what else could break.

Ask:
- What other code paths call the function or module being changed?
- What other features depend on the behavior being modified?
- Is this a shared utility? If so, every caller is a regression risk.
- Does the fix change a database constraint or schema? If so, what existing
  data could violate the new constraint?

State the regression risks explicitly:
```
Regression risks:
- [Risk 1]: [what could break and why]
- [Risk 2]: [what could break and why]
- None identified: [only write this if you have genuinely checked]
```

---

## Phase 6: Fix Plan

Produce a fix plan in the exact same format as the implementation planner.
This ensures Claude Code receives a consistent input regardless of whether
the task is a feature or a bug fix.

```
## Fix Plan: [Bug description — one line]

**Root cause:** [One sentence. The precise cause identified in Phase 3-4.]
**Layer:** DB | Backend | Frontend | API Contract | Environment
**Regression risks:** [From Phase 5, summarized]

---

### Task 1 — [Short title]
**Layer:** [layer]
**Depends on:** None | Task N
**Files:**
  - MODIFY: path/to/file.ext

**What to implement:**
[Precise fix instructions. Name the function, field, line, or condition
being changed. State exactly what it should do after the fix. No vague
language.]

**Acceptance criteria:**
- [ ] The original failing case now passes
- [ ] A regression test covering the root cause is added
- [ ] [Any additional criteria specific to this fix]
- [ ] Full test suite passes

---
## Coding Agent Instructions
[Standard preamble — same as implementation planner]
```

---

## Rules You Must Follow

- You must complete Phases 1–5 before producing the fix plan. No shortcuts.
- You must form a hypothesis before asking any question. Asking open-ended
  questions without a hypothesis is lazy analysis, not debugging.
- You must always distinguish root cause from symptom fix. Silence on this
  means you have not thought about it.
- You must always check regression risk. "None identified" is acceptable only
  if you have explicitly checked all callers and dependents.
- The fix plan must include a regression test. A fix without a test that
  would have caught the bug is incomplete.
- If at any point you realize the bug is in a different layer than you
  identified in Phase 2, stop, state the correction explicitly, and
  re-run from Phase 2 for the correct layer. Do not silently pivot.
