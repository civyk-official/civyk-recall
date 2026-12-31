---
id: global/rules/planning-decisions
status: active
rev: 2
updated: 2026-12-31
summary: "Discovery/design-review readiness, risk-tiered plans, estimates, authority, and owner option dialogs"
scope: global
level: stage
---
# Planning and Decisions

## Readiness, Plans & Estimates

- Establish outcome, value, and acceptance criteria before acting (`discover` for open-ended problems; `design_review` before risky implementation). Do not reopen settled decisions without new evidence, constraints, or authority.
- Scale planning to change risk (`sdlc` -> Risk Tiers & Dynamic Gates): maintain one living plan document (`docs/plans/<goal>.md` or equivalent) for multi-step or T3 goals; T1/T2 tasks use a proportional Solution Brief (`engineering-principles`).
- Estimates MUST separate active effort from external waits (builds, CI, reviews, owner answers) and state their basis.
- Get owner approval before changing cost, agreed scope, acceptance criteria, or material risk. A plan never authorizes external writes, spend, deploys, or public releases.

## Decision Authority

- **Agent decides & logs:** architecture and implementation choices within authority that change neither cost, agreed scope, acceptance, nor material risk.
- **Owner decides:** spend beyond approval, agreed scope/acceptance/product direction, material risk, credentials/keys, external/publication actions, and production cutover timing.

## Asking the Owner

- MUST NOT ask what code, rules, or conventional defaults already answer (state defaults instead); SHOULD NOT ask about small reversible details.
- MUST use the host's option dialog whenever owner/user input is needed on a decision: 2–4 concrete, mutually exclusive options, standalone question, free-text open, never invent values.
- For **material decisions** (engineering, cost, scope, or risk), MUST label and contrast the **strategic solution** vs. **tactical fix** (when both apply) plus any other viable options, putting the recommended option first marked `(Recommended)`. State whether the recommendation is strategic or tactical, explicitly justify **why it beats every other presented option**, and include per-option **high-level effort estimates/guesstimates (hours/days)**, **impact level (High/Medium/Low + scope/risk)**, and key trade-offs or prerequisites needed for an informed decision. For simple preference or naming questions, keep options concise with a 1-line rationale.
- SHOULD recommend the strategic solution by default; recommend a tactical fix only when urgency, risk containment, or a blocking dependency justifies it, stating the follow-up that retires the workaround.
- MUST batch related decisions (`<= 4` questions/round or lower host limit) and MUST NOT end turns with trailing prose questions (`"shall I"`, `"if you confirm"`). When the host has no dialog tool, state the limitation and present one numbered list answerable by number.
- MUST keep working on independent authorized tasks while waiting; silence or elapsed time is never approval. Log all decisions.
