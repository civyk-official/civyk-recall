---
id: global/rules/sdlc
status: active
rev: 7
updated: 2026-12-31
summary: "Risk-tiered dynamic gates (T0-T3), parity/ablation, code health, review, doc sync, cleanup, and VCS safety"
scope: global
level: stage
---
# Software Development Lifecycle (SDLC)

## Risk Tiers & Dynamic Gates

Classify every change by actual **blast radius and reversibility** (highest matching row wins):
- **T0 Trivial:** no executable behavior change (Q&A, docs, typo, formatting).
- **T1 Low:** 1 module, localized, reversible, existing contract preserved, covered by tests.
- **T2 Medium:** cross-module feature, shared component, API/CLI/MCP flag, config default, or perf refactor; reversible.
- **T3 High:** data loss/corruption, money/paid calls, security/auth/privacy, live cutover, schema migration, or public release.

| Gate | T0 Trivial | T1 Low | T2 Medium | T3 High / Release |
|---|---|---|---|---|
| Brief & design review | Skip / 1 line | 3–4 line brief, self-check | 8-line brief + scoped review | Plan/Design Note + independent review |
| Tests | Doc check only | Lowest reproducing layer | Affected union (`code_tests` + callers) | Critical paths, failure cases, rollback |
| Code health | Skip | Changed-file lint & types | Lint/types + dead/dup ratchet | Full gates; coverage/mutation at release |
| Post-code review | Skip | Self-critique | Scoped check if risks flagged | 1 fresh-context fact-only diff review |
| Doc sync | `Docs: none impacted` | Touched behavior/flag only | Impacted contracts/`README`/guides | Full doc & code-wiki audit + drift checks |
| Closeout | Direct reply | Brief evidence; note if durable | Closeout + durable note/loop | Mandatory closeout w/ live proof & rollback |

## Testing & Self-Review

- Use `code_tests(action="recommended"|"for_file")` during iteration; run scoped checks for ordinary merges (reusing valid passing results whose verified inputs have not changed) and widen to full gates only on shared infrastructure, T3 high-risk changes, or binding release/CI contracts. Run independent checks in parallel where safe.
- MUST NOT claim tests passed without running them on unchanged verified inputs (rerun when inputs changed). Review your diff for edge cases, validation, error/retry paths, and authorization.
- **Independent review for risky changes:** Changes at T3 (data, money, security, live path, hard to undo) SHOULD get 1 fresh-context independent review with diff, baseline, acceptance criteria, and raw evidence (own/persona review is self-review, not independent).
- **Regression, parity & ablation:** Add a fail-then-pass regression test at the lowest reproducing layer for bug fixes and test the defect class. When porting/replacing against a reference, verify observable outputs and side effects against deterministic fixtures. Any claimed quality lift from a heuristic, reranked, or ML pipeline MUST report a same-query held-out ablation against its deterministic baseline. Automated tests MUST NOT call real paid APIs (use fakes/fixtures).

## Code Health & Quality Gates
<!-- routing: stages=implement,verify,build,merge,release -->

- **Stack toolchains (SHOULD):** Maintained code repos SHOULD adopt one maintained, version-pinned tool per fitting category: (1) format/lint/type check, (2) dead code & unused dependencies, (3) duplicate code, (4) affected tests via `code_tests` + `code_symbol` callers, and at milestones/releases (5) test coverage and (6) targeted mutation testing on critical files (e.g. TS: `Knip`/`jscpd`/`Stryker`; Python: `vulture`/`jscpd`/`mutmut`; Rust: `clippy`+`cargo-machete`/`jscpd`/`cargo-mutants`; .NET: Roslyn/`jscpd`/`Stryker.NET`).
- **First-run check & event-driven nudges:** On the first substantive task in a code repo, inspect manifests/CI for missing categories, recommend 1–2 established tools with a baseline-ratchet setup (MUST NOT install deps/CI gates without owner approval), and save the choice (`adopted`, `deferred + trigger`, `n/a`) in `project:<slug>` memory. Stay silent on routine work; re-surface only at milestones/releases or when real duplication, dead code, or hollow-test bugs occur.
- **Ratchet & safety invariants (MUST):** Configured gates MUST NOT add new findings (keep legacy findings in a shrinking committed baseline). Affected tests MUST combine Recall's code map (`code_tests`/`code_symbol`) with the project selector. Every finding is only a candidate: before deleting code or tests, all fitting evidence (callers, automation, switches, stored data, coverage) MUST agree; one objection keeps it with reason written down.
- **Refactoring & test hygiene:** Exclude fixtures/migrations/generated code from copy-paste detectors; refactor duplication only when blocks share one domain rule (avoid premature abstraction). Flag assertion-free, tautological, duplicate, or permanently skipped tests during review/milestones.

## Documentation & Spec Sync (Pre/Post Close-Loop)

- Before closing a loop or cutting a release, sync every impacted doc proportional to risk tier: `README`, user/ops guides, specs, CLI/MCP references, and starter default rules (`docs/default-rules/` when conduct/protocol changes).
- Run repo doc checks (`doc-links`, `doc-drift`, or equivalent) and fix broken links or undocumented env vars/routes before committing.

## Post-Build & Release Cleanup

- Keep the **live** artifact/image plus **1 rollback**; remove only verified **task-owned** disposable resources (temp files, stopped test containers/networks, unused superseded images for this task). Verify ownership, shared-resource usage, retention policy, and authorization before deleting shared images, remote refs, or another session's worktree.
- **Worktrees:** Use `<=1` task worktree per working agent (none for reviews/measurements/gates); post-merge, confirm commits landed, remove the owned worktree, and delete the merged local branch without `-D`.
- **Process & lock release:** After interrupting or killing a background process, release held locks/resources and verify release in the same turn.

## VCS Safety & Completion Evidence

- Use conventional commit messages without `Co-Authored-By`. Keep commits focused. MUST NOT force-push shared/default branches, pass `--no-verify`, or commit `.env`/secrets/scratch files.
- Report exact observed results: paths, commands, exit codes, counts, and measured numbers; distinguish verified facts from assumptions or skipped checks.
- **Verify live state ("edited on disk != done"):** For authorized runtime deployments/restarts affecting a running server, daemon, container, hook, or scheduled job, verify the restarted live service and any touched background jobs/locks before claiming done. For source-only work without deployment authority, report source-only validation honestly and track pending live verification separately.
