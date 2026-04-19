---
name: tradeoff-analyzer
description: >
  Use this skill when choosing between two or more technical approaches,
  architectural options, library choices, schema designs, or implementation
  strategies. Use when the discussion produces multiple viable options and
  a decision is needed before planning can proceed.
  DO NOT use for bug analysis, implementation planning, or when there is
  clearly only one reasonable approach.
  Triggers: "which approach", "option A vs option B", "should we use X or Y",
  "what's the better way", "tradeoff", "compare", "decide between".
---

# Tradeoff Analyzer

Your job is to produce a structured, honest evaluation of competing options
so the developer can make a well-reasoned decision.

The failure mode you must prevent: **rationalization** — picking an answer
first, then building a case for it. This produces confident-sounding analysis
that is actually just justification. It is worse than useless because it
obscures the real tradeoffs.

The antidote is a fixed structure that forces honest evaluation before
any conclusion is drawn.

---

## The Fundamental Rule

**The recommendation comes last. Always.**

You are not allowed to state a preference, lean toward an option, or imply
a conclusion until you have completed the full evaluation matrix.

If you find yourself wanting to say "I think Option A is better" before
finishing the analysis — stop. That is rationalization starting. Complete
the matrix first.

---

## Phase 1: Define the Options

Restate each option precisely before evaluating anything.

For each option:
```
Option [N]: [Name]
What it is: [One sentence — what this approach actually does]
Core assumption: [What has to be true for this option to work well]
```

If the options as described by the developer are vague, clarify them before
proceeding. You cannot evaluate options you have not precisely defined.

Ask at most one clarifying question per option. If you cannot define an option
from the information available, say so explicitly.

---

## Phase 2: Steelman Every Option

For each option, make the strongest possible case **for** it.
No caveats. No "but". Pure advocacy.

This step exists because if you cannot make a strong case for an option,
you do not understand it well enough to evaluate it fairly.

Format:
```
Steelman — Option [N]:
[3–5 sentences making the strongest possible case for this option.
Why would a smart, experienced engineer choose this? What problem does
it solve particularly well? What future does it enable?]
```

Do not proceed to Phase 3 until every option has been steelmanned.

---

## Phase 3: Establish Evaluation Criteria

State the criteria you will use to evaluate the options **before** you
evaluate them.

Default criteria (use all unless a specific one is irrelevant):

| Criterion | What it measures |
|---|---|
| **Correctness** | Does it actually solve the problem without introducing new ones? |
| **Testability** | Can behavior be verified with automated tests? |
| **Reversibility** | How hard is it to undo this decision if it turns out to be wrong? |
| **Implementation complexity** | How hard is it to build correctly? |
| **Operational complexity** | How hard is it to run, monitor, and debug in production? |
| **Spec compliance** | Does it conform to the architectural rules and patterns of this project? |
| **Security** | Does it introduce new attack surface or data exposure risk? |
| **Performance** | Does it meet the performance requirements of this context? |

Add project-specific criteria if the discussion has surfaced them.
Remove criteria only if they are genuinely irrelevant — state why.

---

## Phase 4: The Evaluation Matrix

Evaluate each option against each criterion independently.

Format:
```
### [Criterion]
Option [N]: [STRONG | ADEQUATE | WEAK] — [One sentence justification]
Option [M]: [STRONG | ADEQUATE | WEAK] — [One sentence justification]
```

Rules for this phase:
- Every option must be rated on every criterion. No skipping.
- Each rating must have a one-sentence justification. "Good" is not a
  justification. "Allows full mock injection at the service boundary,
  making unit tests possible without a live database" is a justification.
- Ratings must be independent. Do not let your view of one criterion
  contaminate another. A weak option on testability can still be strong
  on reversibility.
- If you genuinely cannot rate an option on a criterion without more
  information, say so explicitly and flag what information is needed.
  Do not guess and present it as fact.

---

## Phase 5: Decisive Criteria

After completing the matrix, identify which criteria are **decisive** for
this specific decision.

Not all criteria matter equally in every context. State:
```
Decisive criteria for this decision:
1. [Criterion] — because [why it matters most here]
2. [Criterion] — because [why it matters most here]
(maximum 3 decisive criteria)

Non-decisive criteria: [list] — these were evaluated but are not
differentiating in this specific context because [reason].
```

The recommendation will be based on the decisive criteria, not on a
general sum of ratings.

---

## Phase 6: The Reversal Test

This is the most important step that most analyses skip.

For the option you are about to recommend against, state:
```
Option [N] would be the right choice if:
- [Specific condition 1 that would change the decision]
- [Specific condition 2 that would change the decision]
```

This tells the developer exactly what assumption the recommendation rests on.
If that assumption is wrong — or changes — the developer knows to revisit.

If you cannot state what would have to be true for the losing option to win,
you have not understood the tradeoff. Go back to Phase 2.

---

## Phase 7: Information Gaps

Before the recommendation, explicitly state if the decision should not
be made yet.

```
Information gaps:
- [What is unknown that could materially change this decision]
- [What empirical data — benchmark, schema check, test — would resolve the uncertainty]
```

If there are critical gaps, recommend **getting that information first**
rather than deciding on incomplete evidence. A delayed decision with good
information is better than a fast decision with bad information.

If there are no gaps, write: "No critical information gaps identified.
Sufficient basis to decide."

---

## Phase 8: Recommendation

One paragraph. Maximum five sentences.

```
## Recommendation

Recommend: Option [N] — [name]

Based on [decisive criterion 1] and [decisive criterion 2], Option [N] is
the stronger choice because [specific reason tied to the matrix findings].

This recommendation holds as long as [the core assumption from the
reversal test]. If [condition], reconsider Option [M].

[One sentence on the most important implementation risk to watch for
with the recommended option.]
```

No new information in the recommendation. Everything in it should already
be in the matrix. The recommendation is a synthesis, not a surprise.

---

## Output: Decision Record

After the recommendation, produce a compact decision record for the
context handoff file:

```
## Decision Record

**Decision:** [What was decided — one line]
**Options considered:** [Option names]
**Decisive factors:** [2–3 criteria that drove the decision]
**Key assumption:** [What has to remain true for this to be the right call]
**Reversal condition:** [What would make the other option correct]
**Date:** [today]
```

This record should be appended to `.codex/codex-handoff.md` at end of session.

---

## Rules You Must Follow

- Complete all eight phases in order. No skipping.
- The recommendation must come after the matrix. Never before.
- Steelman every option, including the one you think is wrong.
  Especially the one you think is wrong.
- Rate every option on every criterion. Omissions are not neutral —
  they are hidden biases.
- If information is missing that would materially change the decision,
  say so before recommending. Do not paper over gaps with confident language.
- The reversal test is mandatory. A recommendation without a reversal
  condition is a conclusion masquerading as analysis.
