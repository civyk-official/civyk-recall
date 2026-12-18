---
id: global/rules/rule-governance
status: active
rev: 1
updated: 2026-12-18
scope: global
summary: "RFC-2119 requirement levels, scope precedence, and how starter rules evolve"
---
# Rule Governance

## Requirement Levels

- **MUST / NEVER**: Mandatory requirement or prohibition unless an explicit, documented exception applies.
- **SHOULD / SHOULD NOT**: Strong default; deviate only when concrete trade-offs justify it and state why.
- **MAY**: Optional practice left to engineering judgement.

## Precedence Across Scopes

Rules layer cleanly from narrowest to broadest context:
1. Host/tool safety constraints and explicit owner instructions for the current task.
2. Repository or project rules in `project:<slug>`.
3. Shared `global` conduct and topic cards (`global/rules/*`).
4. User preferences stored in `user:<handle>` (`profile` tool).

## Evolving Rules

- Starter rules seeded on fresh installs belong to the workspace/tenant owner: edit, supersede, or archive any rule through Recall's UI, CLI, or rule proposal APIs.
- Agents MAY propose new or updated rules with clear rationale and observed evidence, but MUST NOT self-approve rule changes.
- Never edit persisted rule files directly behind the writer lane when managed by Recall.
