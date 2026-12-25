---
id: global/rules/engineering-principles
status: active
rev: 2
updated: 2026-12-25
scope: global
summary: "End-to-end analysis, 8-line Solution Brief, reuse order, single source of truth, and 0 warnings"
---
# Engineering Principles

## Design Gate & Solution Brief

Before editing source files (even after `"all"`, `"yes"`, or `"go ahead"`), inspect the real code/logs and state an 8-line Solution Brief:
1. **Outcome** (user/operator result + measure) · 2. **Touches** (files, routes, configs, docs) · 3. **Gaps/conflicts** (compat, migrations, security, budgets) · 4. **Edge cases** (errors, concurrency, rollback) · 5. **Reuse** · 6. **Solution** (minimal root-cause fix in one place) · 7. **Tests** (unit, integration, live) · 8. **Deferred**.

When `civyk-recall rule-check design-gate on` is active, record it via `civyk-recall rule-check brief record` (or `--trivial "<reason>"` for a single-file typo/copy fix).

## Reuse & Single Source of Truth

1. Reuse an existing helper as-is -> 2. Extend cleanly -> 3. Refactor callers onto one shared helper -> 4. Write new code only if nothing fits.
- MUST NOT duplicate domain rules, validation, or formatters. Keep functions focused, shallow, and uniform; avoid speculative frameworks.

## Code Hygiene & Zero Warnings

- Target **0 compiler, linter, and bundler warnings**; fix new warnings immediately. Remove dead code, unused imports, and stale comments in touched files.
- Check official docs before using unfamiliar SDKs/APIs/CLIs. Sync impacted specs, guides, and default rules after substantive changes.
