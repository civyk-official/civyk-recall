---
id: global/rules/rule-governance
status: active
rev: 5
updated: 2026-12-31
summary: "RFC-2119 levels, precedence, moral-first authoring & rule-check lint, owner-approved evolution"
scope: global
level: stage
---
# Rule Governance

## Requirement Levels

- **MUST / MUST NOT:** Mandatory unless an explicit documented exception applies.
- **SHOULD / SHOULD NOT:** Strong default; deviate only with concrete trade-off rationale.
- **MAY:** Optional practice left to engineering judgement.

## Precedence (Highest First)

1. Host/tool safety constraints and explicit owner task instructions.
2. Project rules (`project:<slug>`).
3. Shared `global/rules/*` conduct and topic cards.
4. User preferences (`user:<handle>`, `profile` tool) — apply within scope wherever not overridden above.

## Skills Under Rules

- Apply skills, plugins, and tools under active global/project rule cards and recorded user preferences; MUST NOT follow a skill step that conflicts with an active rule or user preference (report the conflict in the same turn).

## Moral-First Authoring & Anti-Micro-Card Gate

- Extract transferable norms using **Principle (What), Why (Mechanism), Trigger (When), Action (How), Verification, and Boundary** rather than single-incident stories.
- Keep global rule cards `<= 12` canonical cards, `<= 150` body lines each, `summary <= 140` chars, and free of baked-in dates, attributions, commit IDs, project slugs, hardcoded model names, or machine paths. Merge new universal norms into an existing canonical topic card instead of minting single-incident micro-cards.
- Validate edited starter rule corpora with `civyk-recall rule-check lint --dir <dir>` (use `--require-canonical` only for full 11-card personal canonical corpora). It checks only budgets, the card cap, ISO dates, commit-like IDs, a fixed leak list, pinned-section obligations, and all-caps prose; the other criteria above are review checks.

## Evolving Rules

- Starter rules seeded on fresh installs belong to the tenant owner; edit, supersede, or archive via Recall UI, CLI, or proposal APIs.
- Agents MAY propose rule changes with evidence, but MUST NOT self-approve them or edit Recall-managed rule files directly.
- Autonomous consolidation (`system:sleep`) MUST NOT auto-apply any change to `global/rules/*` or protected boundaries (`core`, `rule-governance`, `nfr` / `security-and-nfr`, identity records, provider adapters, and tool/hook code), and MUST retain 30-day undo trails.
