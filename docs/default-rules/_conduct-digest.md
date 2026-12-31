# Standing Conduct Digest

`global/rules/core` applies first. Call `brain_start(task="...", stage=...)` (optional `risk="trivial|low|medium|high"`) to receive the right topic sections paginated (`<= 18,000` chars/page), or fetch a card directly with `show(bank="global", id="global/rules/<card>")`:

| Topic card | Stages / Fetch when |
|---|---|
| `recall-workflow` | `read`, `discover`, `plan`, `design_review`, `implement`, `verify`, `closeout` — 11-stage protocol, top-down ladder & stage-to-tool playbook (14 tools default: 13 core incl. `ask_wiki` + `coord`; 13 when `RECALL_COORDINATION_ENABLED=false`), notes/loops/preferences, wikis |
| `planning-decisions` | `discover`, `plan`, `design_review` — readiness, single plan doc, estimates, decision authority, decision-ready owner option dialogs |
| `engineering-principles` | `discover`, `plan`, `design_review`, `implement` — risk-tiered Solution Brief, proactive anomaly self-challenge, projection consistency, reuse order, modularity, zero warnings, context packets |
| `sdlc` | `design_review`, `implement`, `verify`, `build`, `deploy`, `release`, `merge`, `closeout` — risk-tiered matrix (`T0`–`T3`), tests, parity/ablation, code health gates, self-review, doc sync, cleanup, VCS safety |
| `security-and-nfr` | `design_review`, `implement`, `verify`, `deploy`, `release`, `merge` (contextual / high-risk on `build`) — secrets, data-disclosure authorization, path safety, timeouts, cache retention by semantics, lock lifetimes, blind verification, backups |
| `rule-governance` | Contextual — RFC-2119 levels, precedence, moral-first authoring & `rule-check lint`, owner-approved rule evolution |
| `coordination` | `discover`..`merge`, `closeout` (when multi-agent active) — bootstrap, `coord watch`, message grammar, canonical leases, `coord_findings` challenge & merge gate, handoffs, continuation |
