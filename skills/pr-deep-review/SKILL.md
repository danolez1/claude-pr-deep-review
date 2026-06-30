---
name: pr-deep-review
description: Use when user asks to deeply review a PR/branch with code-review, security-review, simplify, full test runs, and spec cross-check. Invoke when user says "deep review", "thorough review", "review this PR with code-review and security-review", or invokes /pr-deep-review. Takes args of branches, task details, and optional reference doc.
---

# PR Deep Review

End-to-end branch/PR review that combines code-review, security-review, simplify, real test runs, and spec cross-check in a single pass. Produces an evidence-backed report.

## Arguments

Free-form text containing any of:
- **branch** (required) — PR branch name (e.g., `topic/feature-5907`) or PR number
- **base** (optional) — base branch (default: try `upstream`, then `develop`, then `main`)
- **task details** (optional) — Japanese or English task description, acceptance criteria, etc. Paste verbatim from ticket
- **reference doc** (optional) — absolute path to spec file (e.g. Notion export `.md`) to cross-check against

If args ambiguous, ask once for the missing piece (branch is non-negotiable).

## Process

Follow phases in order. Use TodoWrite to track. Verification-before-completion applies to every claim.

### Phase 0 — Setup

1. Identify primary repo dir (cwd or nearest `.git`). If user names a subdir (e.g. `gonow-backend`), `cd` into it.
2. `git fetch origin <branch> <base>` to update refs.
3. **Worktree decision**:
   - If repo uses generated files + pnpm workspace (look for `prepare:generate-*` scripts in `package.json` or CLAUDE.md note "Worktrees don't work for test runs"), do NOT use a worktree. Stash + `git checkout` the branch in main repo.
   - Otherwise: `git worktree add /tmp/<repo>-<branch-slug> origin/<branch>`.
4. Resolve base branch: try `<base>` if provided, else `git merge-base --fork-point origin/<branch> develop || ... main`. State chosen base.

### Phase 1 — Inspect Diff

1. `git diff <base>...<branch> --stat`
2. `git log <base>..<branch> --oneline` (list commits)
3. `git diff <base>...<branch>` (full diff). For large diffs (>2000 lines), split by file.
4. Open every changed file via Read (not just diff hunks — enclosing functions are in scope).

### Phase 2 — Codebase Pattern Comparison

For each new file (controller/service/repository/entity/test), find adjacent siblings of the same kind:
- `ls <dir>` to enumerate, pick 1–2 closest analogues
- Read those analogues; note convention divergences

Common patterns to compare:
- AuthZ: does service call `auth.getPermission(...)` + throw `Forbidden*Request`?
- Repository: does query interface `extends PermissionCondition`? Are `permittedCompanyId/Left/Right` propagated?
- Routes: kebab-case vs snake_case
- `@OpenAPI` tags
- DTO naming (`code`/`name` with `name:` override vs full property names)
- Test setup: `connection` var, `afterEach logout`, 401/403/isolation cases

### Phase 3 — code-review

Invoke via `Skill` tool: `Skill(skill: "code-review")` OR run the 5-angle review inline if skill unavailable. Cover:
- Line-by-line diff scan
- Removed-behavior auditor (what guards/invariants dropped)
- Cross-file tracer (callers / callees)
- Language-pitfall specialist (null/undefined, falsy-zero, `==`, closures)
- Wrapper/proxy correctness

Output as JSON array of findings ranked by severity.

### Phase 4 — security-review

Invoke `Skill(skill: "security-review")`. Filter to HIGH/MEDIUM only. Skip DoS, secrets-on-disk, rate-limit per skill rules.

Pay special attention to:
- AuthN bypass (`@Authorized()` missing)
- AuthZ bypass (no permission gate, no tenant scoping)
- SQL injection (unparameterized queries)
- Information leakage in responses
- Repository methods with no filter that callers could misuse

### Phase 5 — simplify

Invoke `Skill(skill: "simplify")` OR scan inline for quality cleanups:
- Dead code (unused query params, never-called branches)
- Test divergence from sibling spec patterns
- Trailing whitespace/blank lines in classes
- SELECT fixtures with duplicate columns (entity mis-decoration upstream)

### Phase 6 — Run Tests (verification-before-completion)

State the test command, run it, read the exit code, count pass/fail.

1. **Regenerate** if repo has generated files (gitignored). Common in GoNOW: `pnpm prepare:generate-files.ts`, `pnpm prepare:generate-errors`. Without this, you'll see `EntityMetadataNotFoundError` or `Property '...' does not exist on type 'typeof Errors'`.
2. **Unit tests** — run only PR-touched specs first:
   - GoNOW: `npx vitest run --project ut <test-file>`
   - Generic: `pnpm test -- <test-file>`
3. **DB/integration tests** — Docker postgres must be up:
   - GoNOW: `bun test:db -- --run <test-file>` (slow first-run; templates DB setup ~15min)
   - Background via `run_in_background: true` then poll with Monitor watching the PID
4. **Typecheck**: `pnpm app:typecheck` (or repo equivalent). Exit 0 required.
5. **Lint (PR files only)**: `npx eslint <PR file list>`. Whole-repo lint may fail on pre-existing infra/ issues — verify baseline on `develop` to distinguish PR-introduced from pre-existing.

For each: report `pass X/Y` with exit code.

### Phase 7 — Test Coverage Gap Analysis

Read the spec/acceptance criteria. For each criterion, find a test that asserts it. List gaps explicitly:
- Happy path covered?
- 401 unauthenticated case?
- 403 forbidden (without permission) case?
- Cross-tenant isolation (login as different company)?
- Empty result case?
- Edge cases mentioned in spec (e.g. soft-delete filter)?

### Phase 8 — Spec Cross-Check

If `reference doc` arg provided, Read it. Build a table:

| Requirement | Status | Evidence |
|---|---|---|
| <quote from spec> | ✓/✗/N/A | code line ref or test |

Flag wrong assumptions, omissions, or unsupported requirements.

### Phase 9 — Report

Final structured markdown:

1. **Setup** — worktree path, base, commits inspected
2. **Verification Results table** — every test/check + evidence (command + exit code + counts)
3. **Critical Findings** — HIGH-severity must-fix items, each with file:line and the adjacent-convention quote that proves the deviation
4. **Code Review Findings** — severity table
5. **Security Review** — HIGH/MEDIUM only with exploitation scenarios
6. **Simplify** — quality cleanups
7. **Spec Cross-Check** — requirement table
8. **Wrong Assumptions / Omissions** — explicit list
9. **Recommended Action** — block-merge? what to fix first?

### Phase 10 — Cleanup

- Remove worktree: `git worktree remove <path> --force`
- Restore original branch if you used stash+checkout: `git checkout <original> && git stash pop` (if anything stashed)

## Iron Rules

- **No completion claim without evidence**: every "tests pass" line needs the command + exit code + pass/fail count quoted from output. Same for typecheck/lint.
- **Pre-existing failures must be proven**: if whole-repo lint fails, re-run on `<base>` to confirm same failures exist there. Otherwise the PR introduced them.
- **Regen before test**: if test fails with "no metadata for X" or "property does not exist on Errors", run `prepare:generate-*` first. Do NOT report failure without regen.
- **Adjacency proves convention**: when flagging a deviation, quote the line from the sibling file (with path:line) that proves the convention.
- **Never trust agent summaries**: if you spawn subagents, read the actual output file, not the summary.

## Output Discipline

- Caveman tone per user CLAUDE.md (drop articles/filler; technical terms exact)
- File references as markdown links: `[file.ts:42](path/to/file.ts#L42)`
- No em-dashes. Anywhere.
- No `Co-Authored-By: Claude` in any commits (forbidden globally).

## Tools Used

- `Bash` for git, pnpm, npx, docker
- `Read` for file inspection
- `Skill` for nested code-review / security-review / simplify
- `Agent` (Explore subagent) for codebase pattern searches when scope is broad
- `Monitor` for long test runs (poll PID until exit, emit per status change)
- `TodoWrite` to track 8–10 phases

## Anti-Patterns

- Running `pnpm check` once and reporting "fails" without separating PR errors from pre-existing
- Reporting test pass without showing `Tests N passed (N)` line
- Quoting an adjacent-convention deviation without naming the adjacent file
- Skipping spec cross-check because the task description was already pasted in chat
- Silently dropping a phase because "it looked clean"
