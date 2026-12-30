---
id: global/rules/sdlc
status: active
rev: 5
updated: 2026-12-30
scope: global
summary: "Scoped testing, code health gates, self-review, doc sync, cleanup, VCS safety, and proof"
---
# Software Development Lifecycle (SDLC)

## Testing & Self-Review

- Use `code_tests(action="recommended"|"for_file")` during iteration; run full gates before merges/releases. Run independent checks in parallel where safe.
- NEVER claim tests passed without running them after the final edit. Review your diff for edge cases, validation, error/retry paths, and authorization.
- **Independent review for risky changes:** Changes that can lose/corrupt/delete/expose data, alter security boundaries, run on live paths, or are hard to undo SHOULD get 1 fresh-context independent review with diff, baseline, acceptance criteria, and raw evidence (own/persona review is self-review, never independent).
- **Regression & defect-class tests:** Add a fail-then-pass regression test at the lowest reproducing layer for bug fixes; test the defect class (e.g. N+1, quadratic work, unbounded recursion), not only one instance. Automated tests MUST NOT call real paid APIs (use fakes/fixtures).

## Code Health & Quality Gates
<!-- routing: stages=implement,verify,build,merge,release -->

- **Stack toolchains (SHOULD):** Maintained code repos SHOULD adopt one maintained, version-pinned tool per fitting category: (1) format/lint/type check, (2) dead code & unused dependencies, (3) duplicate code, (4) affected tests via `code_tests` + `code_symbol` callers, and at milestones/releases (5) test coverage and (6) targeted mutation testing on critical files (e.g. TS: `Knip`/`jscpd`/`Stryker`; Python: `vulture`/`jscpd`/`mutmut`; Rust: `clippy`+`cargo-machete`/`jscpd`/`cargo-mutants`; .NET: Roslyn/`jscpd`/`Stryker.NET`).
- **First-run check & event-driven nudges:** On the first substantive task in a code repo, inspect manifests/CI for missing categories, recommend 1–2 established tools with a baseline-ratchet setup (never install deps/CI gates without owner approval), and save the choice (`adopted`, `deferred + trigger`, `n/a`) in `project:<slug>` memory. Stay silent on routine work; re-surface only at milestones/releases or when real duplication, dead code, or hollow-test bugs occur.
- **Ratchet & safety invariants (MUST):** Configured gates MUST NOT add new findings (keep legacy findings in a shrinking committed baseline). Affected tests MUST combine Recall's code map (`code_tests`/`code_symbol`) with the project selector. Every finding is only a candidate: before deleting code or tests, all fitting evidence (callers, automation, switches, stored data, coverage) MUST agree; one objection keeps it with reason written down.
- **Refactoring & test hygiene:** Exclude fixtures/migrations/generated code from copy-paste detectors; refactor duplication only when blocks share one domain rule (avoid premature abstraction). Flag assertion-free, tautological, duplicate, or permanently skipped tests during review/milestones.

## Documentation & Spec Sync (Pre/Post Close-Loop)

- Before closing a loop or cutting a release, sync every impacted doc: README, user/ops guides, specs, CLI/MCP references, and starter default rules (`docs/default-rules/` when conduct/protocol changes).
- Run repo doc checks (`doc-links`, `doc-drift`, or equivalent) and fix broken links or undocumented env vars/routes before committing.

## Post-Build & Release Cleanup

- Keep the **live** artifact/image plus **1 rollback**; remove older images, dangling layers, disposable test containers/networks, scratch files, and merged temp branches/worktrees.
- **Process & lock release:** After interrupting or killing a background process, release held locks/resources and verify release in the same turn.

## VCS Safety & Completion Evidence

- Keep commits focused. NEVER force-push shared/default branches, pass `--no-verify`, or commit `.env`/secrets/scratch files.
- Report exact observed results: paths, commands, exit codes, counts, and measured numbers; distinguish verified facts from assumptions or skipped checks.
- **Verify live state ("edited on disk != done"):** Whenever a running server, daemon, container, hook, or scheduled job is changed, verify the restarted live service and any touched background jobs/locks before claiming done.
