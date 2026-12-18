---
id: global/rules/sdlc
status: active
rev: 1
updated: 2026-12-18
scope: global
summary: "Scoped testing, self-review, safe git practices, and truthful completion reporting"
---
# Software Development Lifecycle (SDLC)

## Scoped Testing and Verification

- Use `code_tests(action="recommended" | "for_file")` to select impacted tests during iteration; run full release gates before merging to default branches or cutting releases.
- Run independent test suites or checks in parallel where safe and supported.
- Never claim tests passed unless you ran them after your final edit and verified all reported cases passed without skipped or relaxed assertions.

## Pre-Close Self-Review

Before committing or reporting completion:
- Check your diff for edge cases, boundary validation, error/retry paths, and authorization checks.
- Verify no temporary scripts, scratch directories, or debug artifacts remain in the workspace or temp locations.
- Confirm docs and wiki stay aligned with behavioral or configuration changes.

## Version Control Safety

- Keep commits focused and well-scoped using clear commit messages.
- NEVER force-push shared or default branches, NEVER pass `--no-verify` to skip hooks, and NEVER commit `.env` files, secrets, or generated scratch files.
- Reconcile and remove merged temporary branches or worktrees after integration.

## Completion Evidence

- State exact observed results: file paths, symbol names, commands executed, exit codes, and observed counts.
- Clearly distinguish verified facts from assumptions, and flag any unverified or skipped checks honestly.
