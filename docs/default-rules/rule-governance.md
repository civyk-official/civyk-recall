---
id: global/rules/rule-governance
status: active
rev: 2
updated: 2026-12-25
scope: global
summary: "RFC-2119 levels, scope precedence, and owner-approved rule evolution"
---
# Rule Governance

## Requirement Levels

- **MUST / NEVER:** Mandatory unless an explicit documented exception applies.
- **SHOULD / SHOULD NOT:** Strong default; deviate only with concrete trade-off rationale.
- **MAY:** Optional practice left to engineering judgement.

## Precedence (Narrowest Wins)

1. Host/tool safety constraints and explicit owner task instructions.
2. Project rules (`project:<slug>`).
3. Shared `global/rules/*` conduct and topic cards.
4. User preferences (`user:<handle>`, `profile` tool).

## Evolving Rules

- Starter rules seeded on fresh installs belong to the tenant owner; edit, supersede, or archive via Recall UI, CLI, or proposal APIs.
- Agents MAY propose rule changes with evidence, but MUST NOT self-approve them or edit Recall-managed rule files directly.
