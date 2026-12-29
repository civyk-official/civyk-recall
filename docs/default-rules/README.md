# Default Starter Rules

When `civyk-recall-server` provisions a fresh `database_first` tenant on first use (via `shared_banks::seed_global`), it seeds the compacted `v0.7.0` starter rules in this directory into the shared `global` bank (aligned with `stage_rules::must_floor_slugs` across all 9 stages):

- `core.md` (`global/rules/core`) — Core conduct rules (`[C1]`–`[C8]`), including the Mandatory Stage Protocol (`[C2]`), outbound secret hygiene (`[C3]`), Design Gate (`[C4]`), doc sync & cleanup (`[C7]`).
- `_conduct-digest.md` (`conduct_md`) — Compact stage/topic routing index for `brain_start(stage=...)` and on-demand `show`.
- `recall-workflow.md` (`global/rules/recall-workflow`) — Mandatory 9-stage protocol, `next_cursor` pagination, `closeout_required`, Recall's 12 MCP tools (read-only `code_*`), wiki read vs CLI/worker write paths, effective/live-state verification, and bank boundaries.
- `engineering-principles.md` (`global/rules/engineering-principles`) — End-to-end analysis, 8-line Solution Brief, reuse order, DRY/modularity, zero build warnings, doc sync, and Two-Profile Sub-Agent Context Packets.
- `sdlc.md` (`global/rules/sdlc`) — Scoped testing, code health & quality gates (first-run stack check, baseline ratchet, evidence-before-deletion, test hygiene), self-review, independent fresh-context review for risky changes, pre/post close-loop documentation & spec sync, post-build/release cleanup (live + 1 rollback), VCS safety, live-state verification, and truthful completion evidence.
- `security-and-nfr.md` (`global/rules/security-and-nfr`) — Secret custody & outbound screening, path/symlink safety, atomic owner-only persistence (`private_io`), no silent degradation, explicit resource caps, paid calls off by default, untrusted-text firewall, rate-limit hard-stop, and backups/rollback.
- `rule-governance.md` (`global/rules/rule-governance`) — RFC-2119 levels, scope precedence, and owner-approved rule evolution.
- `coordination.md` (`global/rules/coordination`) — Default Co-Agent Protocol (injected only when coordination is active; 0 tokens solo): bootstrap, post-compaction stage protocol, immediate peer-message priority SLA, `START/DONE/PROBLEM/LOCK/FREE/NEXT` grammar, locks/leases, scope & subagent inheritance, background `>30s` runs, handoffs with Two-Profile Context Packets & `evidence_refs`, constructive peer challenge (`origin: peer-untrusted`), and multi-milestone continuation.

## Behavior and Opt-Out

- **Existing or git-backed tenants are untouched:** seeding only runs when a brand-new `global` bank row is created for a fresh tenant (`unset -> database_first`), and uses `ON CONFLICT DO NOTHING`.
- **Provider-global protocol rules:** running `civyk-recall setup` also merges the 7-line Mandatory Stage Protocol (`<!-- civyk-recall:protocol:begin/end -->`) into every detected AI provider's user-global instruction file (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, `~/.cursor/rules/civyk-recall.mdc`, `~/.codeium/windsurf/memories/global_rules.md`) alongside repo-local instruction files and MCP wiring.
- **Fully customizable:** starter rules are regular `global` bank records; edit, supersede, or archive any of them in the Recall UI, CLI, or MCP tools.
- **Opt-out:** set `RECALL_SEED_DEFAULT_RULES=false` in `deploy/.env` (or server environment) before first start if you want an empty `global` bank.
