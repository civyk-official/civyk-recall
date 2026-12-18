# Default Starter Rules

When `civyk-recall-server` provisions a fresh `database_first` tenant on first use (via `shared_banks::seed_global`), it seeds the generic starter rules in this directory into the shared `global` bank:

- `core.md` (`global/rules/core`) — Core conduct rules (`[C1]`–`[C8]`), surfaced automatically at session start.
- `_conduct-digest.md` (`conduct_md`) — Compact routing index pointing agents to the topic cards below.
- `recall-workflow.md` (`global/rules/recall-workflow`) — Driving Recall's 12 MCP tools, code intelligence, wiki authoring, and session closeout.
- `engineering-principles.md` (`global/rules/engineering-principles`) — End-to-end analysis, reuse first, DRY/modularity, and targeting zero build warnings.
- `sdlc.md` (`global/rules/sdlc`) — Scoped testing, self-review, VCS safety, and truthful completion evidence.
- `security-and-nfr.md` (`global/rules/security-and-nfr`) — Secret custody, path/symlink safety, atomic persistence, rate-limit handling, and backups.
- `rule-governance.md` (`global/rules/rule-governance`) — RFC-2119 levels, scope precedence, and how rules evolve.

## Behavior and Opt-Out

- **Existing or git-backed tenants are untouched:** seeding only runs when a brand-new `global` bank row is created for a fresh tenant (`unset -> database_first`), and uses `ON CONFLICT DO NOTHING`.
- **Fully customizable:** starter rules are regular `global` bank records; edit, supersede, or archive any of them in the Recall UI, CLI, or MCP tools.
- **Opt-out:** set `RECALL_SEED_DEFAULT_RULES=false` in `deploy/.env` (or server environment) before first start if you want an empty `global` bank.
