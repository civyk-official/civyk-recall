---
id: global/rules/engineering-principles
status: active
rev: 7
updated: 2026-12-31
summary: "Risk-tiered Solution Brief, proactive anomaly self-challenge, projection consistency, reuse, and 0 warnings"
scope: global
level: stage
---
# Engineering Principles

## Design Gate & Solution Brief

Before editing source files (even after `"all"`/`"yes"`/`"go ahead"`), MUST inspect code/logs and state a **Solution Brief** scaled to the change's risk tier (`sdlc` -> Risk Tiers & Dynamic Gates):
- **T0 Trivial:** 1 line.
- **T1 Low:** 3–4 lines (outcome/cause, touches, reuse choice, scoped check).
- **T2 Medium:** 8-line **Solution Brief**: 1. **Outcome** · 2. **Touches** · 3. **Gaps/conflicts** · 4. **Edge cases** · 5. **Reuse** · 6. **Solution** (minimal root-cause fix in one place) · 7. **Tests** · 8. **Deferred**.
- **T3 High:** 8-line **Solution Brief** plus a Design Note (cause, invariant, source of truth, consumers, alternatives, rollback).

When the local Pre-Edit Design Gate hook (`civyk-recall rule-check design-gate on`) is enabled, that local hook enforces all 8 brief fields: record via `civyk-recall rule-check brief record` (or `--trivial "<reason>"` for a T0 / single-file typo or copy fix; for T1+ under an active local gate, populate all 8 fields concisely).

## Proactive Anomaly Detection & Self-Challenge
<!-- routing: stages=discover,plan,design_review,implement,verify,build,deploy,release,merge -->

- **Challenge accepted baselines:** MUST NOT passively treat disproportionate duration, spend, noise, fragility, weak defaults, over-broad permissions, or confusing UX as normal across any SDLC stage — whether a sudden outlier or a longstanding baseline.
- **Measure before acting:** Profile or inspect to verify the real root cause before changing anything.
- **Remediate within authority:** Fix in-area authorized defects at the shared root cause with before/after evidence. Surface out-of-area or scope/cost/risk-crossing findings via `planning-decisions` option dialog or a concrete `brain_loop` with evidence and trigger.
- **Anti-churn guardrail:** Target measurable waste, defect classes, risk, or user harm; avoid speculative rewrites or endless cosmetic polish once acceptance is met.

## Execution Speed & Live Emergencies

- **80-20 boundary:** 80-20 governs build order, increment size, and check depth — MUST NOT cut analysis, strategic design, or data/money/security edge cases (defer rare cases visibly with a trigger).
- **Live emergency containment:** When live systems lose/expose data or money or block users, MAY apply an authorized reversible stop-gap first — label it stop-gap, verify it restored service, and open a same-session loop for the real strategic fix.
- **Same-hour proof & never idle:** Prove fixes immediately via replay, forced condition, real-data copy, or live check (avoid multi-day soak periods). Parallelize independent work and pick up the next unblocked authorized item while waiting on builds, tests, reviews, or owner input.

## Reuse & Single Source of Truth

1. Reuse an existing helper as-is -> 2. Extend cleanly -> 3. Refactor callers onto one shared helper -> 4. Write new code only if nothing fits.
- MUST NOT duplicate domain rules, validation, or formatters. Keep functions focused, shallow, and uniform; avoid speculative frameworks.
- **Projection granularity invariant:** Whenever an aggregate or parent entity is filtered or sliced for display, API output, reporting, or narration, every derived metric, polarity, rank, and wording shown for that slice MUST be computed from that exact slice (or explicitly labeled as whole-aggregate context).

## Code Hygiene & Zero Warnings

- Target **0 compiler, linter, and bundler warnings**; fix new warnings immediately. Remove dead code, unused imports, and stale comments in touched files.
- Check official docs before using unfamiliar SDKs/APIs/CLIs. Sync impacted specs, guides, and default rules after substantive changes.

## Sub-Agent Delegation (Context Packets)

Pass the right compact packet from context already held (zero extra pre-research; MUST NOT dump raw files or full chat logs):

- **Execution / Handoff Packet** (implementers, refactors, fixes, dependent work): goal/done criteria, owned edit boundary + starting pointers (`file`, `symbol`, ~line range), known contracts/signatures/pitfalls, and exact verification scope (or `"parent runs unified gate"`). **Consumer rule:** jump directly to pointers, read target lines verbatim right before editing, and skip repo-wide re-scans unless a caller/contract is missing. Bounded intra-provider edit sub-agents carrying parent constraints do NOT need to re-drain multi-page `brain_start` rules.
- **Independent Review / Fresh-Debug Packet** (reviewers, auditors, red-teamers, stalled-task escalations): fact-only scope (diff/files, baseline commit, acceptance criteria, raw command outputs). Explicitly omit parent hypotheses or rationales to prevent confirmation bias.
