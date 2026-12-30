---
id: global/rules/engineering-principles
status: active
rev: 5
updated: 2026-12-30
scope: global
summary: "End-to-end analysis, 8-line Solution Brief, reuse order, single source of truth, and 0 warnings"
---
# Engineering Principles

## Design Gate & Solution Brief

Before editing source files (even after `"all"`/`"yes"`/`"go ahead"`), MUST inspect code/logs and state an 8-line Solution Brief:
1. **Outcome** (user/operator result + measure) · 2. **Touches** (files, routes, configs, docs) · 3. **Gaps/conflicts** (compat, migrations, security, budgets) · 4. **Edge cases** (errors, concurrency, rollback) · 5. **Reuse** · 6. **Solution** (minimal root-cause fix in one place) · 7. **Tests** (unit, integration, live) · 8. **Deferred**.

When `civyk-recall rule-check design-gate on` is active, record it via `civyk-recall rule-check brief record` (or `--trivial "<reason>"` for a single-file typo/copy fix).

## Execution Speed & Live Emergencies

- **80-20 boundary:** 80-20 governs build order, increment size, and check depth — NEVER cuts analysis, strategic design, or data/money/security edge cases (defer rare cases visibly with a trigger).
- **Live emergency containment:** When live systems lose/expose data or money or block users, MAY apply an authorized reversible stop-gap first — label it stop-gap, verify it restored service, and open a same-session loop for the real strategic fix.
- **Same-hour proof & never idle:** Prove fixes immediately via replay, forced condition, real-data copy, or live check (never multi-day soak periods). Parallelize independent work and pick up the next unblocked authorized item while waiting on builds, tests, reviews, or owner input.

## Reuse & Single Source of Truth

1. Reuse an existing helper as-is -> 2. Extend cleanly -> 3. Refactor callers onto one shared helper -> 4. Write new code only if nothing fits.
- MUST NOT duplicate domain rules, validation, or formatters. Keep functions focused, shallow, and uniform; avoid speculative frameworks.

## Code Hygiene & Zero Warnings

- Target **0 compiler, linter, and bundler warnings**; fix new warnings immediately. Remove dead code, unused imports, and stale comments in touched files.
- Check official docs before using unfamiliar SDKs/APIs/CLIs. Sync impacted specs, guides, and default rules after substantive changes.

## Sub-Agent Delegation (Context Packets)

Pass the right compact packet from context already held (zero extra pre-research; never dump raw files or full chat logs):

- **Execution / Handoff Packet** (implementers, refactors, fixes, dependent work): goal/done criteria, owned edit boundary + starting pointers (`file`, `symbol`, ~line range), known contracts/signatures/pitfalls, and exact verification scope (or `"parent runs unified gate"`). **Consumer rule:** jump directly to pointers, read target lines verbatim right before editing, and skip repo-wide re-scans unless a caller/contract is missing. Bounded intra-provider edit sub-agents carrying parent constraints do NOT need to re-drain multi-page `brain_start` rules.
- **Independent Review / Fresh-Debug Packet** (reviewers, auditors, red-teamers, stalled-task escalations): fact-only scope (diff/files, baseline commit, acceptance criteria, raw command outputs). Explicitly OMIT parent hypotheses or rationales to prevent confirmation bias.
