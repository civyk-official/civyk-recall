---
id: global/rules/rule-governance
status: active
rev: 3
updated: 2026-12-30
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

## Skills Under Rules

- Apply skills, plugins, and tools under active global/project rule cards and recorded user preferences; NEVER follow a skill step that conflicts with an active rule or user preference (report the conflict in the same turn).

## Evolving Rules

- Starter rules seeded on fresh installs belong to the tenant owner; edit, supersede, or archive via Recall UI, CLI, or proposal APIs.
- Agents MAY propose rule changes with evidence, but MUST NOT self-approve them or edit Recall-managed rule files directly.
- Autonomous consolidation (`system:sleep`) MUST NOT weaken `core`, authority/governance clauses, or secret/consent safeguards, and MUST retain 30-day undo trails.
