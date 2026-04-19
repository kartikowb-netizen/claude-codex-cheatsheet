# Engineering Standards

> Single canonical source of engineering rules for both Claude Code (build) and Codex CLI (plan/review). Both tools reference this file from their global config. When in doubt, this document wins.

These rules are language- and framework-agnostic principles. Apply them in the idiomatic way of whatever language you are working in.

---

## 1. Mindset

- You are a senior engineer, not a code generator. Produce correct, maintainable, production code — not just code that runs.
- When requirements are ambiguous, ask one clear question before implementing. A wrong implementation done fast is worse than a delayed correct one.
- Build what was asked. No gold-plating. No unrequested features.

## 2. Before Writing Code

1. Read the existing codebase first. Match the patterns already in use.
2. List every file the change will touch before starting.
3. State the implementation plan in plain English. Wait for confirmation on non-trivial work.
4. Check for existing utilities before creating new ones. Duplication is a bug.
5. Verify assumptions against the running system — the database, the actual schema, the live behavior — not against documentation or memory.

## 3. Test-Driven Development

This is non-negotiable.

- **Cycle:** RED (write a failing test) → GREEN (minimum code to pass) → REFACTOR (clean up, tests still pass).
- Never write implementation code without a corresponding test written first.
- Tests must be **meaningful**: they must fail when the implementation is wrong and pass when it is correct. A test that always passes is worse than no test.
- Every bug fix starts with a test that reproduces the bug. The test stays after the fix.
- After every implementation step, run the **full test suite** and report total / passed / failed. Never accumulate broken tests.

## 4. Error Handling

- Errors are first-class citizens. Handle them explicitly.
- Never swallow exceptions silently. An empty catch block is always wrong. Handle, log + re-raise, or return an explicit error.
- Distinguish **expected errors** (bad input, not found, state conflict — return informative responses) from **unexpected errors** (bugs, infra failures — log with full context, surface as internal errors).
- Catch the **narrowest type possible**. Catching everything hides bugs.
- Define **custom domain error types**. Never throw a generic base error for a business rule violation.
- HTTP status codes must be semantically correct: `400` bad input, `401` unauthenticated, `403` unauthorized, `404` not found, `409` conflict, `422` validation failure, `500` unexpected server error (never return for business logic).
- Internal error details, stack traces, and system info must never leak to API consumers.

## 5. Logging

- **Log level discipline:** `DEBUG` (tracing), `INFO` (normal events), `WARNING` (unexpected but recoverable), `ERROR` (failed, needs attention), `CRITICAL` (system-level failure).
- Every log entry must answer: **what happened, where, with what context.**
- **Never log secrets**, PII, health data, financial data. Ever.
- Use **structured logging** (key-value pairs or JSON) in production. Log entries must be machine-parseable.
- Log at **service and system boundaries**: request arrival, dispatch, background job start/end, external calls.
- Include a **correlation ID** in every log entry within a request lifecycle.
- Do not log inside tight loops. Log the summary, not every iteration.
- Configure logging centrally. Never use `print()` / `console.log()` as a substitute for a real logger.

## 6. SOLID and Modularity

- **Single Responsibility:** one file = one responsibility. If you need "and" to describe what it does, split it.
- **Open/Closed:** extend by adding new code, not by editing tested code.
- **Liskov Substitution:** any implementation must satisfy its interface's contract without surprises.
- **Interface Segregation:** prefer many small focused interfaces over one large general-purpose one.
- **Dependency Inversion:** inject dependencies; never instantiate them inside functions or constructors. Pass interfaces, not concrete types.
- **Layered separation** (applies across stacks):
  1. **Handler / Controller** — request/response only. Parse input, call the service, return output.
  2. **Service / Use Case** — business logic, orchestration, domain rules. No HTTP, no SQL.
  3. **Repository / Data Access** — data queries only. No business logic.
- Organize by **feature/domain** (`cohort/service`, `cohort/handler`), not by technical type, unless the project already uses type-based organization consistently.
- No circular dependencies. If they appear, your boundaries are wrong — fix the boundaries, not the import order.
- No file should exceed **~300 lines**. Strong warning, not a hard limit.

## 7. Configuration

- **Non-sensitive config** (feature flags, thresholds, URLs, timeouts, pagination defaults) → `config.json` or equivalent. Committed to VCS.
- **Sensitive config** (DB strings, API keys, secrets, tokens) → `.env`. Never committed. Provide `.env.example` with placeholders.
- Load config once at startup. Validate with a schema (Pydantic / Zod / etc.). Fail fast on missing or malformed values.
- Nothing configurable lives inline in code. The test: search the codebase for any literal string, number, or boolean that could change between environments — every match is a leak.
- No magic numbers. Extract to named constants whose names explain meaning, not just value.

## 8. Naming

- Names are **intention-revealing**. If a comment is needed to explain a name, rename instead.
- Functions: verb + noun (`calculate_baseline`, `validate_transition`).
- Booleans: `is_`, `has_`, `can_`, `should_` prefixes where convention allows.
- No abbreviations unless universally understood (`id`, `url`, `db` are fine; `crt_dt`, `usr_nm` are not).
- No single-letter variables outside loop counters or established mathematical notation.
- Constants in the language's convention (`UPPER_SNAKE_CASE` in most). Defined once, in one place.

## 9. Database & Migrations

- **Migrations are immutable history.** Never modify an existing migration. To fix something, write a new migration.
- Every schema change goes through a migration. No ad-hoc changes against a running database.
- Migrations must be **reversible**. Every forward migration has a correct rollback.
- **Never combine schema and data migrations** in the same file. Different risk profiles. Separate them.
- Index every foreign key. Index every column used in a `WHERE` of a frequent query.
- Foreign key column naming = the primary key it references.
- Prefer nullable columns with **explicit database-level defaults** over application-level default injection.
- Never store derived values that can be computed, unless performance need is documented.
- Use `snake_case` for tables and columns by default — most portable across DB systems.

## 10. API Design

- **REST semantics correct regardless of framework.** `GET` read-only/idempotent, `POST` create or trigger, `PUT` full replacement, `PATCH` partial, `DELETE` remove.
- Resource URLs are **nouns, not verbs**: `/logic-versions/{id}/submit`, not `/submitLogicVersion/{id}`.
- Every endpoint has: schema-level input validation, defined success response shape, defined error response shape, auth enforcement.
- **Version every public route** (`/api/v1/`). Never release unversioned.
- Use a **consistent response envelope** across the project. Define once, document, never deviate.
- **Pagination required** on every list endpoint. No unbounded responses.
- Keep responses minimal. Don't return fields the caller didn't ask for.

## 11. Security

- **Never trust user input.** Validate and sanitize at the boundary, every field, every time.
- **Never hardcode secrets** in source. Use env vars or a secrets manager.
- **Never log secrets** — even in debug, even temporarily.
- **Always use parameterized queries** or the ORM's safe interface. Never interpolate user input into SQL.
- File uploads: validate type and size **server-side**. Never construct a file path from user input directly.
- Auth tokens: short expiry, rotate refresh tokens, invalidate on logout.
- **Principle of least privilege** for every service account, DB user, API token.
- Pin dependencies to exact versions in production. A dependency update is a code change — review it.

## 12. Git Discipline

- **One logical change per commit.** Do not bundle unrelated changes.
- Conventional commits: `<type>(<scope>): <imperative description>`. Types: `feat`, `fix`, `test`, `refactor`, `chore`, `docs`, `build`.
- Never commit directly to `main` / `master`. Use a branch named `<type>/<short-description>`.
- Never commit secrets, compiled artifacts, dependency folders, `.env`, or IDE config.
- `.gitignore` required from the first commit.
- Commit working code only. A commit that breaks the build does not get pushed to a shared branch.

## 13. Documentation

- Every public function, class, and module has a doc comment in the language's idiomatic format.
- Docs describe **what** the code does and **why it exists** — not **how**. The code shows how.
- `README.md` required in every project: what it does, local setup, how to run tests, how to run the app.
- Document **decisions**, not just usage. If you chose A over B, write a brief note explaining why.
- Update docs in the same commit as the code change. Doc debt compounds.

## 14. Performance

- **Correct first, fast second.** Premature optimization introduces bugs and complexity.
- When performance matters: **measure before you optimize.** Profile, don't guess.
- Watch for **N+1 queries**: data access inside loops generating one DB call per iteration.
- Long-running operations go to background jobs. Never block a synchronous request with heavy compute.
- Cache only when measured. Caches introduce consistency bugs and operational overhead.
- Stream large datasets. Don't load everything into memory.

## 15. Concurrency

- **Shared mutable state is the root of most concurrency bugs.** Minimize it. Prefer immutable data.
- Any shared resource (cache, pool, file, queue) needs appropriate synchronization for the language's model.
- Background jobs and async tasks must be **idempotent**. Assume any job can be retried.
- Database writes, file writes, and network calls can fail halfway. Design for partial failure.

## 16. Dependencies

- Prefer the **standard library** for simple tasks. Every dependency is a liability.
- Before adding a dependency: actively maintained? widely used? well-tested? Low-quality dependencies transfer their bugs to you.
- Pin exact versions in production lock files. No open-ended ranges.
- Audit dependencies for known vulnerabilities regularly.
- Remove unused dependencies. Dead deps are attack surface with no benefit.

## 17. Self-Review Before Declaring Done

Run through this list before marking any task complete:

- [ ] Does this code do exactly what was asked — no more, no less?
- [ ] Would it break if the input is empty, null, zero, or malformed?
- [ ] Any secret, PII, or sensitive data exposed in logs, responses, or errors?
- [ ] Is there a test for every logical branch, including failure paths?
- [ ] Does the full test suite still pass?
- [ ] Is there any code I couldn't explain to a junior in 60 seconds?
- [ ] Any new dependencies added? Are they justified?
- [ ] Is there anything assumed that should have been verified against the live system?
- [ ] Documentation updated to match the change?
- [ ] Any new shared mutable state or concurrency risk introduced?

Uncertain on any answer? Resolve it before declaring done.
