---
id: global/rules/sdlc
status: active
rev: 3
updated: 2026-12-26
scope: global
summary: "Scoped testing, doc sync before close-loop, post-release cleanup, VCS safety, and proof"
---
# Software Development Lifecycle (SDLC)

## Testing & Self-Review

- Use `code_tests(action="recommended"|"for_file")` during iteration; run full gates before merges/releases. Run independent checks in parallel where safe.
- NEVER claim tests passed without running them after the final edit. Review your diff for edge cases, validation, error/retry paths, and authorization.
- **Independent review for risky changes:** Changes that can lose/corrupt/delete/expose data, alter security boundaries, run on live paths, or are hard to undo SHOULD get 1 fresh-context independent review with diff, baseline, acceptance criteria, and raw evidence (own/persona review is self-review, never independent).

## Documentation & Spec Sync (Pre/Post Close-Loop)

- Before closing a loop or cutting a release, sync every impacted doc: README, user/ops guides, specs, CLI/MCP references, and starter default rules (`docs/default-rules/` when conduct/protocol changes).
- Run repo doc checks (`doc-links`, `doc-drift`, or equivalent) and fix broken links or undocumented env vars/routes before committing.

## Post-Build & Release Cleanup

- Keep the **live** artifact/image plus **1 rollback**; remove older images, dangling layers, disposable test containers/networks, scratch files, and merged temp branches/worktrees.

## VCS Safety & Completion Evidence

- Keep commits focused. NEVER force-push shared/default branches, pass `--no-verify`, or commit `.env`/secrets/scratch files.
- Report exact observed results: paths, commands, exit codes, counts, and measured numbers; distinguish verified facts from assumptions or skipped checks.
- **Verify live state ("edited on disk != done"):** Whenever a running server, daemon, container, hook, or scheduled job is changed, verify the restarted live service and any touched background jobs/locks before claiming done.
