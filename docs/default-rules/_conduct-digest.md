# Standing Conduct Digest

`global/rules/core` applies first. Call `brain_start(task="...", stage=...)` to receive the right topic sections paginated (`<= 18,000` chars/page), or fetch a card directly with `show(bank="global", id="global/rules/<card>")`:

| Topic card | Stages / Fetch when |
|---|---|
| `recall-workflow` | `read`, `plan`, `verify`, `closeout` — Stage Protocol, 12 read-only/memory MCP tools, notes/loops/preferences, wikis |
| `planning-decisions` | `plan`, `read` — readiness, single plan doc, estimates, decision authority, decision-ready owner option dialogs |
| `engineering-principles` | `plan`, `implement` — Solution Brief, reuse order, modularity, zero build warnings, doc sync |
| `sdlc` | `implement`, `verify`, `build`, `deploy`, `release`, `merge`, `closeout` — tests, code health gates, self-review, doc sync, cleanup, VCS safety |
| `security-and-nfr` | `implement`, `verify`, `build`, `deploy`, `release`, `merge` — secrets, screening, path safety, timeouts, backups |
| `rule-governance` | Contextual — RFC-2119 levels, scope precedence, rule proposals |
| `coordination` | `plan`..`merge`, `closeout` (when multi-agent active) — bootstrap, message grammar, locks, handoffs, peer challenge, continuation |
