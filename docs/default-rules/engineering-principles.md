---
id: global/rules/engineering-principles
status: active
rev: 1
updated: 2026-12-18
scope: global
summary: "End-to-end analysis, reuse first, single source of truth, modularity, and zero build warnings"
---
# Engineering Principles

## Analyse End to End Before Editing

- Understand the real cause (for bugs) or requirement (for features), affected callers and consumers, edge and failure cases, configuration/UI/docs impact, and how you will verify the fix before writing code.
- Rule out surface explanations by checking the actual implementation and logs; never rely on guesswork.

### Solution Brief (Required Before Code Edits)

Before editing source files (even after short replies like `"all"`, `"yes"`, or `"go ahead"`), write a concise 8-line Solution Brief:

1. **Outcome:** What changes for users/operators and how success is measured.
2. **Touches:** Exact modules, routes, configs, UI views, and docs affected.
3. **Gaps/conflicts:** Compatibility, migrations, security boundaries, or budget limits checked.
4. **Edge & failure cases:** Error paths, concurrency, offline/empty states, and rollback.
5. **Reuse:** Existing helpers, abstractions, or patterns reused or extended.
6. **Solution:** The minimal root-cause design in one shared place.
7. **Tests:** Unit, integration, and live verification steps.
8. **Deferred:** Related work intentionally left out of this change.

When the Pre-Edit Design Gate hook is enabled (`civyk-recall rule-check design-gate on`), record this brief with `civyk-recall rule-check brief record` (or `--trivial "<reason>"` for a single-file typo/copy fix).

## Reuse First, Then Extend Cleanly

- Search the codebase first with `code_search` / `code_symbol` (`engineering` reuse order):
  1. Reuse an existing helper or abstraction as-is.
  2. Extend an existing helper or shared module cleanly.
  3. Refactor existing and new callers onto one shared implementation.
  4. Write new code only when no existing path fits cleanly.

## One Source of Truth and Modular Design

- MUST NOT duplicate domain rules, validation logic, or formatters across call sites; extract one shared helper or parameterize differences.
- Keep functions small and single-purpose with shallow nesting and early returns.
- Handle variants uniformly through data tables, enums, or shared code paths rather than ad-hoc special cases.
- Avoid speculative frameworks or abstractions not justified by current requirements.

## Code Hygiene and Zero Build Warnings

- Target **0 compiler, linter, and bundler warnings** across backend, CLI, and frontend builds; fix newly introduced warnings immediately and never silence checks carelessly.
- Remove dead code, stale comments, and unused imports in every file you touch; keep unrelated comments intact.
- Check current official documentation before implementing against an unfamiliar SDK, API, or CLI.
- Check after substantive code changes whether specifications, user docs, or the codebase wiki should be updated.
