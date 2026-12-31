# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.9.0] - 2027-01-01

### Added

- **DB-native DeepWiki (migrations `0116`–`0118`) & `/wiki` repository hub:** Code Wiki pages, versions, chunks, coverage, settings, and `wiki_memory_links` now live directly in Postgres with branch-head staleness bands (`cosmetic` / `body_only` / `structural`), citation relocation, graph-clustered 5-layer taxonomy, deterministic `code_edges` Mermaid diagrams, `WikiPatch` surgical section patching, deterministic `memory-code-drift` linting, a 200-question blind evaluation harness, and a dense 2-column `/wiki` repository hub with Quick vs Deep Ask Wiki and live progress feedback.
- **Promoted top-level `ask_wiki` MCP tool & code-intelligence upgrades:** `/mcp` now exposes **13 core tools** (incl. `ask_wiki`) plus the conditional 14th `coord` tool by default (`14` tools total; `RECALL_COORDINATION_ENABLED=false` leaves `13` core tools). Added `code_symbol(action="callees"|"flow")`, `code_search(mode="outline")`, hybrid 4-channel RRF `semantic`, symbol-level `is_test` filtering, batch `fqns` in `detail`, and a `1.5 s` dirty-worktree hedge.
- **Dynamic 11-stage SDLC, Stage-to-tool playbook & moral-first Sleep:** added `RiskTier`, `Stage::Discover`, and `Stage::DesignReview` (removing `Build` from `closeout_required`), an empirically verified Stage-to-tool playbook (`recall-workflow.md`, `_conduct-digest.md` `design_review` routing, and bundled `civyk-recall-code` skill), structured moral-first Sleep discovery + `civyk-recall rule-check lint`, async `session-history` ingestion (`RECALL_SESSION_HISTORY_SYNC=1` opt-in sync), and advisory `Grep|Glob` `PreToolUse` guidance.
- **Constructive-criticism `coord_findings` & live SSE daemon cache (migrations `0119`, `0121`–`0123`):** added threaded `coord_findings` lifecycle (`GET .../coord/findings`, admin `POST .../override`, `coord finding list`), explicit `severity`/`stance`/`review_requested`, non-author `accept_verified` + 16-char verification note, server-counted 2-round escalation, merge/release/deploy gate, 1-stream daemon SSE invalidator + `<1 ms` allowlisted coord cache, and `coord watch --since-now`.
- **API key labels (migration `0120`) & human-readable UI labels:** added `PATCH /v1/tenants/{tenant}/keys/{key_id}` for key labels and replaced raw internal IDs across Audit, Inbox, Health, Jobs, Review, and Sessions screens.

### Changed

- **Upgraded starter default rules (`docs/default-rules/*`) & bundled skill:** refreshed all 8 seeded default rules (plus `README.md` and `_conduct-digest.md`) with `discover`/`design_review`, the Stage-to-tool playbook, proactive anomaly self-challenge, moral-first capture, and updated `coord_findings` challenge rules; shortened bundled `civyk-recall-code/SKILL.md` description under `MAX_DESCRIPTION` (`200` chars) and updated CLI/REST wiki references.
- **Sliding-TTL caching:** defaulted working caches to sliding expiration policies rather than unbounded retention.

### Fixed

- **Daemon `StoreCache` memory spike & segment compaction:** filtered cold `StoreCache` opens to live blobs and ran `prune_and_compact` after `upload_head`, collapsing uncompacted segment counts and cutting steady-state daemon RAM from multi-GB spikes down to `~100–300 MB`.
- **`ask_wiki` small `token_budget` fallback:** synthesis modes (`answer`/`deep`/omitted) no longer starve section retrieval with a small caller `token_budget`, eliminating false `"no wiki sections matched"` degradations while bounding final output.
- **`setup --provider <subset>` `.git/info/exclude` preservation & hook matcher upgrades:** preserved existing entries from other harnesses on subset reruns, upgraded strict-subset `PreToolUse` matchers in place (adding `Grep|Glob`), and deduplicated legacy protocol pointer blocks.
- **Playbook & doc parity:** aligned `coord_enforce` wording with the actual 3-state default (`auto` runs hooks when signed in with fail-closed gates dormant; `off` disables both; `on` enables fail-closed gates), updated tool counts to 13 core + conditional 14th `coord`, and fixed CLI wiki/reindex syntax in docs.

## [0.8.4] - 2026-12-30

*(Rolls up `0.8.2` and `0.8.3` since public `0.8.1`.)*

### Fixed

- **K14 retrieval eval MRR resolution (`show.rs`, `metrics.rs`):** `LiveIds` now resolves working-tree-deleted `HEAD` redirect stubs (`superseded_by`) in a single batched `git cat-file --batch` pass ahead of successor-less `archive/MANIFEST.jsonl` rows (handling `-c core.quotepath=false -z` and non-blob entries cleanly), marks already-retired or purged-project deletions as archived without hiding accidental active deletions, and drops unresolved gold entries belonging to purged `projects/<slug>/` folders.
- **`coord watch` & `coord msg inbox` stale cached session token (`403`):** when a *cached* (non-explicit) `session_token` file hits `403 session_forbidden`, the CLI retries once without `X-Civyk-Coord-Session-Token` (matching tokenless `GET /coord/messages` for MCP-bootstrapped sessions) and removes the stale token file on `200` via compare-and-delete. Explicit token flags/env are never bypassed.
- **Auto-applied Stage 4B `source_count=0` (`sleep.rs`, `stage4_promotion.rs`):** threads `source_refs` through `PlannedOp::UpsertRecordCard`, `ApprovedOpExecution::UpsertRecordCard`, Stage 4A project-card promotion, and `build_sleep_card_row` (merging/deduplicating over existing payloads) so `payload.source_refs` persists accurately for `GET /v1/tenants/{tenant}/sleep/auto-applied`.
- **Symbol-free wiki citation gate & `/health` card label:** relaxes strict `>= 3` code-symbol citation demand on wiki pages whose grounding files hold `< 3` symbols (fixing `getting-started` `wiki_draft_failure`); renames `/health` `Database` card to `Readiness & DB`.
- **Metered API spend parity on `/inbox`:** Home's `API spend · 7 d` tile now shares `windowOf` and billing filtering with `/spend` (strictly excluding `billing = "subscription"` estimates), displaying `unpriced` instead of `$0.00` or subscription totals when API rows lack pricing, surfacing the unpriced call count visibly instead of in a hover-only tooltip, and restoring the drill-down link to `/spend`.
- **Failed and retrying background jobs on Home:** restored failed and retrying job visibility inside the `System` tile note (linking directly to `/jobs` when nonzero and `/health` when checks need attention).
- **Live refresh & SSE parity:** lifted `spend` and `jobs` reads into `/inbox`, eliminated the duplicate `coordApi.status` request, and wired Refresh and SSE events (`jobs.changed`, `providers.changed`, `sleep.changed`) to keep the KPI ledger live.
- **Mobile `360px` header, orphan tile & first fold:** shortened `Adv (16)` to an icon + count below `400px` so the user avatar never wraps onto a second row; turned the odd 5th metric tile (`New since visit`) into a full-width horizontal activity row below `768px`; moved `Install app` and collapsed `Getting started` below the active `Open` queue so actionable rows appear above the bottom tabs at `360×800`.

### Changed

- **Cleaner Home hierarchy & KPI ledger:** reordered `/inbox` to `Header → KPI ledger (1 : 1 : 1.35 : 1 : 1.15 on desktop) → Open queue (with inline filter chips & sort) → Getting started (when open work exists) → Sleep digests & undo`; shortened `Since your last visit` to `New since visit` (moving the timestamp to the note slot so it never truncates at any viewport); aligned padding and Light-mode divider contrast across `.strip-grid` and `.metric-row-4`; deduplicated `/spend` Y-axis `<$0.0001` ticks; styled the Bottom Dock shortcut as `<Kbd>Ctrl+\`</Kbd>`.
- **Triage & Sleep polish:** added per-row pending state, bounded-concurrency bulk actions with deduplicated error reporting, `Undo` toast actions for acknowledge/snooze, symmetric `S` snooze/unsnooze toggle with key hint, mouse/touch `Select` checkbox/menu support, overdue loop prominence and title tooltips, plain-language copy (`30-day undo window`), matching danger `Undo record` button variant, and sort/pagination/`aria-live` count in `Auto-applied by Sleep` (hiding noisy `0 sources` badges).

## [0.8.2] - 2026-12-30

### Changed

- **Unified action-first Home (`/inbox`, redirecting `/overview -> /inbox`):** merged the duplicate read-only `/overview` preview into `/inbox`, removing `Overview` from the sidebar and keyboard chords (`G O`) while preserving old links via redirect (`/overview` -> `/inbox`).
- **Elevated hairlined KPI ledger across all screens:** retired `MetricStrip.tsx` and standardized `Inbox`, `Usage`, `BankDetail`, `MemoryMap`, `Spend`, and `Evals` onto one upgraded `MetricTile` ledger component featuring muted `12 px` icons, `tabular-nums`, soft-gradient sparklines, pulsing live dot on active coordination agents, subtle whole-cell hover, and `2 px` semantic top-accent hairlines only on cells needing attention.
- **Live agents KPI cell on `/inbox`:** displays active coordination sessions, leases, and open conflicts with a pulsing live indicator (strictly omitted when coordination is dormant; zero extra calls for non-admins on `/spend`).

## [0.8.1] - 2026-12-30

### Added

- **New default starter rule `planning-decisions.md` (`global/rules/planning-decisions`):** fresh `database_first` installs now seed 8 active global starter rules (`core` + 7 topic cards), adding planning readiness, single living plan doc, active-effort vs. wait estimates, agent vs. owner decision authority, and decision-ready option dialogs (strategic vs. tactical + alternatives, `(Recommended)` first with comparative rationale, effort in hrs/days, impact level, and no trailing prose questions).
- **Pre-public-release starter-rules parity gate:** `scripts/release/check_public_deploy.sh` now enforces byte-for-byte parity across every `docs/default-rules/*.md` file (failing on missing, drifted, or stale extra files).

### Changed

- **Upgraded 7 existing starter rules (`docs/default-rules/*`):**
  - `core.md` (`[C8]`): decision-ready option dialogs aligned with `planning-decisions`.
  - `coordination.md`: added `Several Agents in One Repository` (same-day merge, single designated merger, mandatory sync after merges, current-base handovers, branch/worktree cleanup, end-of-day state check).
  - `engineering-principles.md`: added 80-20 safety boundary, live emergency containment + same-session strategic fix loop, same-hour proof, and never-idle rule.
  - `security-and-nfr.md`: added env-var-only generated agent/MCP configs, application runtime isolation, idempotent retries & paid-call unknown-outcome guard, and expand-then-contract rollouts.
  - `sdlc.md`: added fail-then-pass regression & defect-class tests (no real paid APIs) and same-turn lock/process release verification.
  - `rule-governance.md`: added `Skills Under Rules` and `system:sleep` immutability floor.
  - `recall-workflow.md`: added capture vs. promotion clarity and standing prompt hygiene.
  - `_conduct-digest.md` & `README.md`: updated stage routing and index for `v0.8.1`.

## [0.8.0] - 2026-12-30

### Added

- **Dense `/overview` command center:** new top-level route above Inbox (with optional **Set as home** toggle, defaulting to `/inbox`) featuring an RBAC-safe 2×2 equal-height grid across all open queue groups (`Expiring`, `Failing`, `Decision`, `Drifting`), live health/readiness/job/spend checks, active agent coordination sessions & leases, and recent Sleep consolidation runs plus active auto-applied decisions (non-admins see their **Recent sessions**).
- **Desktop Bottom Activity Dock (`` Ctrl+` ``):** collapsible `28 px` bar + `24 px` `StatusStrip` (`160–380 px` resizable, lazy-mounted while collapsed) serving as the single desktop home for **Peer Msgs** (`50` active, search filter, live SSE, expiry clock, `UntrustedQuote`), **Audit** (24 h), **Live Coord** (with live session count badge), and **Sleep**, with route-aware deduplication on `/audit` and `/sessions?tab=live`.
- **Reusable UI kit & workspace preferences:** added `DisclosureSection`, `ResizeHandle`, `MetricStrip`, `ResourceStatus`, `BottomDock`, and `WorkspaceProvider` (per-`tenant.userId` versioned prefs); upgraded `DetailPanel` (`340 px` default width, pin/maximize/`J`/`K`), `DataGrid` (`Enter`-on-sort, visible-order nav, no dead checkboxes), `SearchField` clear button, `Avatar`, and `ToastProvider`.

### Fixed

- **Full-width `/inbox` & duplicate-feed elimination:** removed the lonely `/inbox` right rail and duplicate desktop inline **Peer messages** (mobile/tablet `< 1024 px` keeps a collapsed scrollable disclosure), collapsed **Auto-applied by Sleep** and **Recent Sleep runs** behind state-showing disclosure headers (and fixed `.sleep-auto-toolbar` vertical flex-basis), and auto-collapsed **Getting started** on configured installs with a compact **Health degraded** badge + **View health** link.
- **Balanced `/health` & row-action dedup:** removed the duplicate `CoordinationLivePanel` from `/health` in favor of a compact **Coordination** status card linking to `/sessions?tab=live`, balanced `/health` into `1fr:1fr` columns, and removed redundant row actions (such as the `Inspect` column in `/sessions`).
- **Pluralization & `/inbox` deep-link polish:** fixed singular/plural `"1 check needs attention"` / `"1 needs you"` grammar, improved Dark-mode resize grip contrast, and fixed `/records/:bank/:record` links inside **Auto-applied by Sleep**.

## [0.7.12] - 2026-12-30

*(Includes all changes from unreleased `0.7.11` plus the Stage 4B pending-draft upgrade drain.)*

### Added

- **Stage 4B pending-draft auto-apply upgrade drain:** deterministic, zero-LLM drain inside Sleep (`RECALL_SLEEP_AUTO_APPLY_PROJECT_DECISIONS`, default `true`) re-validates pre-existing pending clean `projects/<slug>/decisions/<slug>.md` Inbox proposals through the exact same `RuleSafetyGate` and Layer 1/2 rules, auto-applies eligible ones into the 30-day undoable **Auto-applied by Sleep** feed, withdraws the drained pending `proposals` rows (`by: system:sleep`), and leaves all `global/rules/*` and `[REVIEW_NOTE]` drafts manual.

## [0.7.11] - 2026-12-30

### Added

- **Tiered Sleep Stage 4B Auto-Approve & Auto-applied UI feed:** clean brand-new `projects/<slug>/decisions/<slug>.md` cards (zero `[REVIEW_NOTE]`, passing `RuleSafetyGate` and Layer 1/2 screens, `<= 150` lines post-render, empty `supersedes`, steady `db_only` bank) now auto-apply automatically behind `RECALL_SLEEP_AUTO_APPLY_PROJECT_DECISIONS` (default `true`; unrecognized values warn and fail closed). All `global/rules/*` promotions and any `[REVIEW_NOTE]` drafts remain manual owner-review proposals. The Inbox **Sleep digests & undo** panel adds an admin-only **Auto-applied by Sleep** feed (`GET /v1/tenants/{tenant}/sleep/auto-applied`) with bank filter, search, **Show undone** toggle, source count, 30-day remaining window, and 1-click Step-Up **Undo** (`POST /v1/tenants/{tenant}/sleep/ops/{op_id}/undo`).
- **`doctor --skip-daemon` & `CIVYK_RECALL_SKIP_DAEMON_FIX`:** opt-out daemon mutation isolation (plus canonical and Windows `\\?\`-stripped isolated `--home` detection) across both `check_version_match` and `check_daemon_service` so smoke tests and isolated installs never overwrite host OS daemon registrations (such as Windows Task Scheduler `\civyk-recall-daemon`).

### Fixed

- **`draft_accept` `write_held` (`injection-probability`) deadlocks:** explicit admin Accept disables only probabilistic Layer 3 (`defense.model = None`) on both git-mirror and `db_only` proposals while keeping Layer 1 (`text_problems`) and Layer 2 (`defense::screen` on NFC/LF-normalized fields) strictly enforced.
- **`coord watch` `403 session_forbidden` on live MCP-bootstrapped sessions:** tokenless read-only `GET /v1/tenants/{tenant}/coord/messages` now permits live MCP-bootstrapped sessions matching `(tenant_id, user_id, key_id)` and `check_caller_key_and_machine`, without refreshing `last_heartbeat_at`.
- **Per-stage Phase-2 `owner_approved` override retirement:** replaced whole-run `llm_calls_used < MAX_SYNTH_BATCHES_PER_RUN` with per-stage `stage{2,3,4}_incomplete` tracking (including post-discovery remaining-backlog verification and malformed-batch `give_up` marking) so clean full-budget 6-call runs retire obsolete overrides without retiring still-needed ones.

## [0.7.10] - 2026-12-30

### Added

- **Stage 4A project-to-global rule promotion (`promote_to_global`):** Stage 4A now reviews active `global/rules/*.md` and `projects/*/decisions/*.md` cards to propose promoting universal project decisions into non-Tier-0 `global/rules/<slug>.md` owner-review drafts (preserving `brain:<src_bank>:<src_card_id>` `source_refs`, keeping `supersedes` empty, verifying `RuleSafetyGate` against full cited decision card bodies, hard-rejecting Tier-0 targets, and checking the 150-line `conduct_md` budget).
- **Stage 2 profile deduplication & safe `sleep-auto` compaction:** added stopword-stripped near-duplicate detection (`is_near_duplicate_pref`) and deterministic `compact_sleep_auto_profile` ahead of Stage 2's headroom gate (`< 160` chars remaining). Compaction touches only `!owner_explicit` entries and validates each individual removal through `RuleSafetyGate` so modal obligations are never weakened.
- **Long-session `T0_OWNER_DIRECT` turn preservation (`session_history`):** separated `MAX_NON_OWNER_TURNS = 2_000` (`tool_call`, `tool_result`, `system_injected`, `assistant`) from `MAX_TURNS = 4_000` with an incremental O(1) counter so long Antigravity/Claude sessions never drop subsequent owner prompts.

### Changed

- **Stage 4B backlog throughput & `stage4_budget`:** added a dedicated `stage4_budget` (`<= 32,000` chars) unclamped from `discovery_budget`'s `16,000` cap, compacted Stage 4A/4B prompt excerpts (`280`/`450` chars), raised `MAX_SYNTH_BATCHES_PER_RUN` (`4` → `6`), `LEARNING_PROMOTION_BATCH_LIMIT` (`30` → `60`), `LEARNING_PROMOTION_RECENT_DAYS` (`30` → `45`), Stage 4B `max_tokens` (`2048` → `4096`), and enabled up to 2 Stage 4B calls per run while reserving discovery call budget when transcripts remain.
- **Stage 1 recent `sleep-auto` lookback & Stage 3 cross-bank dedup:** Stage 1 now looks back over effective `sleep-auto` learnings updated within 72h with ready embeddings (`vector.is_some()`) without stalling the bank's `records` watermark; Stage 3 deduplicates paraphrased titles (including `"linker link.exe"` and `"Empty git grep"` variants) across `target_bank` and `global`.
- **Orphan `sleep_watermarks` & obsolete `owner_approved` cleanup:** Phase-1 prunes orphaned `source_kind = 'records'` `project:%`/`synth:project:%` watermarks whose bank row no longer exists (preserving soft-deleted `archived_at IS NOT NULL` banks). End-of-phase reconciliation retires obsolete pre-run `owner_approved` quarantine overrides (`auto_rejected`) across both Phase-1 and Phase-2 (even when `live_groups` is empty), strictly gated against skip, defer, abort, consent-revoked, char-cap, or provider-error conditions.

### Fixed

- **Stage 1 `owner_approved` stranding:** fixed the cluster-touch check in `stage1_collapse` to match canonicalized target-specific `owner_approved` overrides via `RuleSafetyGate::has_owner_override_for_target`, instead of dropping override clusters behind the watermark.
- **Stage 4B `modal_obligation_weakened` false positives:** recognized `<bank>:learning/...` (`global:learning/...`, `project:<slug>:learning/...`) alongside bare `learning/...` in `check_modal_obligations`, routing episodic learning sources for brand-new Stage 4 cards (`prior_target: None`) to topic-overlapping checks while preserving polarity-flip/carve-out detection and strict conservation when `prior_target` exists.
- **Stale `global/conduct_md` sync & Stage 5 malformed extensions:** `plan_stage6` now deterministically reconciles `global/rules/_conduct-digest.md` against effective non-Tier-0 `global/rules/*.md` cards (adding missing cards such as `coordination`), and Stage 5 ignores malformed digit-suffix extensions (e.g. `.ts31`, `.ts69`) while preserving allowlisted real extensions (`.ps1`, `.woff2`, `.sqlite3`, `.mp4`, etc.).
- **Stage 4A parse-error backoff:** switched Stage 4A parse failures to 3-attempt `record_discovery_parse_failure` backoff instead of immediately locking `RULE_CONSOLIDATION_FP_SCOPE`.

## [0.7.9] - 2026-12-30

### Added

- **Origin-safe stale-while-revalidate `TreeCache` & proactive warming:** when the host daemon times out under heavy CPU load, `code_symbol`, `code_tests`, `code_context`, and semantic fallback immediately serve the last ready **committed** index for the same `(tenant, repo)` (strictly excluding `wt:*` and older `?ref=` entries by `last_used`, tagged `degraded: ["uploaded_index"]` with warming note) while kicking off background warming. Added reserved speculative warm permits (`4/8`), `post_commit` exact Postgres `committed_at` warm trigger, `FALLBACK_RESERVE=4s`, and repo-scoped timeout cooldown across both `code_tools` and `host_tool`.
- **Additive error-code bucketing & `hook` telemetry (`tool-usage-90d`):** added backward-compatible `DayFile.error_rows` (`MAX_ERROR_ROWS_PER_DAY = 128`, `MAX_ERROR_CODES_PER_TUPLE = 6`, strict `sanitize_error_code` allowlist, error-first eviction & `dict` pruning inside `25 KiB/day`), `ToolUsageSample.error_code`, `ToolSummary.top_error_codes`, and `surface = "hook"` drain support (`hook-*.jsonl`, preserving `calls`, `errors`, `latency_sum_ms`, `tok_est`, `error_code`, and `day_utc`).
- **Privacy-safe shell-search classification:** `usage_scan` inspects at most the leading 512 bytes of shell commands in memory (never stored/logged, POSIX-quoting argv arrays) to classify `Bash:search`, `run_command:search`, and `CommandExecution:search`, replacing raw shell counts with upgrade-boundary family rebasing to prevent double-counting or drift.
- **`recall-audit` v2 skill:** bundled `recall-audit` now always saves a downloadable `.md` report (artifact dir, OS Downloads, or `$HOME/.civyk/memory/audits/` — never inside a git repo or `/tmp`) with YAML frontmatter, Summary Metadata table (`provider`, `model`, redacted `session_name`, `conversation_id`, audit window, session & audit-prep start/end/duration, `recall_versions`, `host_load_context`, `coordination_mode`, `compaction_count`, `top_error_codes`, `open_loops_filed`, and `delta_vs_prior_audit`).

### Changed

- **Project-scoped `pending_closeout` isolation:** scoped `pending_closeout` by project/bank/`folder_project()` in both `mcp/mod.rs` and `stage_state.rs` (`pending_closeout_projects`, gating checkout-level writes behind `matches_checkout`) so cross-project `brain_start(stage="release"|"closeout")` calls never leak into or disarm another checkout.
- **`brain_loop` & `coord` CLI ergonomics:** added close-only `brain_loop` aliases (`evidence`, `reason`, `result`) with conflict rejection, `description` summary alias, and action-tailored 1-line JSON error examples; added `coord msg send --evidence file:<path>:<digits>` normalization, client-side `--kind` validation with hints, and `coord status --session <id>`.
- **Guarded vanished-transcript auto-pruning & stale `.tmp` spool sweep:** `hook session-history --pending` now auto-prunes `here` notices with absolute `symlink_metadata` `NotFound` paths older than 10 minutes (preserving fresh, `elsewhere`, `PermissionDenied`, and symlink entries). `Spool::replay_with` sweeps >1 h orphaned non-symlink `*.tmp` files under lock.

### Fixed

- **`code_status({})` empty MCP response & empty `200` handling:** wrapped the repository-list `code_status({})` response via `code_tools::mcp_result` (emitting both `content[0].text` and `structuredContent` + `_meta`), and rejected empty non-202 `200..=299` HTTP responses when a JSON-RPC request expects a body.
- **`tools audit` misclassifications, `recall_versions`, provider normalization & spool count:** removed `read_file` and bare `search` from `BUILTIN_SEARCH_TOOLS`, scoped `unused_recall_tools` strictly to Recall-owned MCP servers and explicit non-`coord/*` CLI mappings, aligned `spool_pending` with `Spool::status()` (`.json` files only), added structured `recall_versions` (incl. `schema_version`, `cli_version`, `daemon_state`), normalized `--provider` aliases (`claude` → `claude-code`, `agy` → `antigravity`, `gemini` → `gemini-cli`), added `failing_recall_tools` so `TOP_TOOLS_LIMIT` never hides failing Recall tools, and escaped Markdown table cells.
- **Hook drain, `exit_error_code`, symlink guards & canonical `draft_accept` test hash:** fixed `drain_mcp_call_batches_at` surface matching, `//` rejection, and `errors <= calls` clamping; fixed `exit_error_code` (`6` → `env_error`, `3` → `conflict_or_not_found`); added `is_link_meta` symlink/junction guards in bundled skill install/sync and `Spool` `dead/` counting; updated `HOOK_HELP` to list all 6 `hook coord` events; and fixed `draft_accept::tests::parse_db_accept_proposal_requires_matching_sha256` to hash canonical JSON.

## [0.7.8] - 2026-12-29

### Added

- **Projects UI with 30-day soft-delete, restore, and auto-purge (migration `0115`):** added the `/projects` Web UI and 3 admin REST routes (`GET /v1/tenants/{tenant}/projects`, `POST .../projects/{key}/soft-delete` requiring `{"confirm": "<key or display_name>"}`, and `POST .../projects/{key}/restore`), daemon `DeletedRepoTracker`, and automated 30-day permanent purge via maintenance retention (`system:retention`). Protected bank kinds (`global`, `legacy`, `user`, `scratch`, `harness`, `wiki`) and non-`steady` cutover banks are refused, and `audit_log` and `agent_session_usage` are always preserved.
- **Universal bundled `code-health-setup` skill:** added stack-agnostic `deploy/skills/code-health-setup/SKILL.md` under `.civyk-recall-bundled.json` (alongside `recall-audit` and `civyk-recall-code`), installed via `civyk-recall setup`/`onboard` and verified by `doctor --fix` and `scripts/release/verify_public_release.sh`.
- **Pinned code-health gate & baseline ratchet:** added `scripts/code-health.sh` and integrated pinned `cargo-machete 0.10.1`, `ruff 0.17.8`, `vulture 2.16`, `knip 6.59.0`, and `jscpd 5.5.0` with a fail-closed line-shift-immune ratchet into `scripts/gate.sh`, alongside dead-code, duplicate-cluster, and test cleanup.

### Changed

- **Stage-rules guardrails, local routing & starter default rules:** hardened `stage_rules` guardrails, local routing, and `pending_closeout` enforcement, and updated starter `docs/default-rules/*` (`README.md`, `_conduct-digest.md`, `coordination.md`, `engineering-principles.md`, and `sdlc.md` with the Code Health & Quality Gates rule promotion).

## [0.7.7] - 2026-12-28

### Added

- **Stage 4B Learning-to-Rule Promotion:** added a 2-stream 3-tuple `COLLATE "C"` keyset cursor (`sleep-auto` first, then recent 30-day learnings) that drafts brand-new rule proposals from recurring verified learnings (`>= 2` distinct banks or `>= 2` trusted `sleep-auto`/owner-explicit distinct-session learnings for `global/rules/*`). Routes all promotions exclusively to owner-reviewed `proposals` with zero silent mutations, reserves synthesis budget for Stage 2/3 when transcripts remain, enforces fail-closed 30-day `target_path` cooldowns, and uses `[REVIEW_NOTE: ...]` annotations for owner-approvable warnings while strictly dropping hard security failures (`secret_detected`, `immutable_tier0_path`, `prompt_injection`, `invalid_sleep_candidate`).
- **Stage 2 headroom guard & Sleep digest dedup:** skips Stage 2 LLM discovery when remaining profile character headroom is below `STAGE2_MIN_HEADROOM_CHARS` (40 chars), deduplicates repeated digest notes with `(×N)`, and appends `render_sleep_synthesis_addon` without duplicating the `# Sleep Consolidation Digest` heading.
- **Extended XSS-safe UI Markdown:** expanded pure React JSX `Markdown.tsx` and wired it across Inbox, CoordinationLive, Code, and Sessions panels.
- **Pinned all-stage guardrails:** `brain_start` now pins a single deduplicated `[planning-decisions#asking-the-owner]` guardrail bullet (and any `<!-- pin: all-stages -->` / `<!-- routing: always -->` section) across all 9 workflow stages.

### Changed

- **Hardened `drafts`, `draft_accept`, and Review UI for `db_only` proposals:** scoped withdrawal matching by `sleep_substage` and `target_path`; added cross-bank `brain:<bank>:<record_id>` `source_refs` resolution; enforced `sha256`, `is_slug`, Tier-0, `defense::screen`, and BOM/CRLF/`\r`-normalized canonical frontmatter rebuild on accept; refused `db_only` writes on git-mirrored banks (`409 bank_not_db_authoritative`); and updated the Review UI to separate `sources` from `supersedes` with cross-bank links and non-admin DB-authoritative notices.
- **Prompt-injection hardening in Sleep LLM discovery:** added case-insensitive tag neutralization, scrubbed headers, provenance-free rule prompts, and metadata-wide secret scanning.

### Fixed

- **`show(bank="global", id="global/rules/core")` false `record_retired`:** active `global/rules/core.md` (`searchable=false` by design) is now served directly instead of reporting `record_retired`.
- **Stage 3 `source_refs` object handling & cursor progress:** handled object `source_refs` entries (`[{"uri": "sleep-run:N"}]`) cleanly and ensured all-scrubbed or over-budget batches advance cursors without stalling.
- **Inbox conflict list React key:** switched conflict rendering to stable `key={c.conflict_id}`.

## [0.7.6] - 2026-12-28

> **Upgrade note:** Pre-`0.7.6` `civyk-recall coord enforce off` deleted the local opt-in file; machines that previously opted out should re-run `civyk-recall coord enforce off` once after upgrading if they want hooks disabled.

### Added

- **Proactive Fact-Based Peer Challenge (`coordination.md` `rev: 3`):** upgraded starter coordination rules with bidirectional `[BLOCKER]`/`[BETTER]`/`[GAP]` challenge duty, 2-round convergence cap, anti-harmful-shift verification, and untrusted-data authority firewall. Added selective `Plan` and `Verify`/`Merge` checklist nudges, static allowlisted hook cues, `civyk-recall coord msg send --severity/--stance/--round` with non-blocking stderr `warnings` (missing `evidence_refs` on `critique`, `challenge_round > 2`), and top-level MCP `coord` arg folding into `metadata`.
- **Sleep Consolidation Stages 2–4 LLM discovery & rule consolidation:** added cross-program `session_commands` pairing + `T0` turn mining, atomic `cli_calls_used` & multi-CLI cap enforcement, and exclusive routing of `global/rules/*` candidates to `db_only`-acceptable `proposals` with zero silent mutations.
- **Shared XSS-safe UI Markdown renderer & Sleep synthesis digest:** added pure React JSX `Markdown.tsx` (no `dangerouslySetInnerHTML`) for Inbox Sleep digests, Review consolidation/standing proposals (with `Show raw source` toggle), and Markdown record cards, plus the structured `## Sleep Synthesis & LLM Discovery` section in Sleep digest reports.

### Changed

- **Coordination on by default & 3-state client policy:** `RECALL_COORDINATION_ENABLED=true` is now the server default (13 MCP tools `<= 10.8 KB`; set `false` to disable), with solo zero-leak via `auto_ephemeral` folding and a `>= 2` live-peer gate. Clients use 3-state `coord enforce` (`auto` default runs hooks when signed in with a `<250 ms` offline negative cache, `on` adds fail-closed `rule-check`/`release-gate`, `off` / `off --all` disables hooks and gates locally with zero network calls; `--json` emits `"mode"` and `"hooks"`).
- **`RECALL_STAGE_GATE` decoupled opt-in:** defaults to `off` and is no longer inherited from `coord enforce on` (enable explicitly via `RECALL_STAGE_GATE=on` or `<data-dir>/stage-gate`).
- **Legacy `consolidate` job retired:** Sleep owns consolidation; `RECALL_JOB_CAPS` entries for `consolidate` emit a warning instead of failing, and queued rows drain as no-ops while `Role::Consolidate` remains available and `standing_refresh` stays manual-only.

### Fixed

- **Sleep Stage 2–4 transcript wedge & safety gate:** replaced the transcript watermark drain with SQL keyset paging to eliminate stalls, and fixed episodic transcript handling in `RuleSafetyGate`.
- **Sleep Stage 0–6 reliability fixes:** offloaded `plan_sleep` to `tokio::task::spawn_blocking` to prevent 60 s job-lease expiry, added `T0_OWNER_DIRECT` turn filtering, prioritized Stage 4 rule consolidation ahead of transcript backlog, added `is_near_duplicate_title` near-duplicate learning dedup (plus prioritized `learning/sleep-*` titles and `source_refs`), and sorted `session_commands` chronologically.

## [0.7.5] - 2026-12-28

### Added

- **Fast precomputed Memory Map:** `GET /v1/tenants/{tenant}/graph` now reads precomputed cluster-graph aggregates (`graph_agg_v = 1`) verified against a `REPEATABLE READ`-snapshot `state_xor` checksum, paired with a write-time `screen_version >= 2` fast path (skipping TOASTed JSON decompression), unified cross-bank edge resolution across all 7 link types, and bounded `GraphResponseCache` + `SingleFlight` with `visible_banks_stamped` invalidation. On a live 24,514-record / 63-bank database, cold `/graph` dropped from **8,237 ms → 534 ms** and warm hits dropped from **6,741 ms → 1 ms** server-side.
- **One-time non-periodic `graph_agg_v1` backfill:** provider workers automatically populate `graph_agg_v = 1` and `state_xor` across non-empty banks once without needing manual refresh.

### Fixed

- **Sleep quarantine lifecycle & safety UX (migration `0114`):** widened `sleep_quarantine.status` to include `auto_rejected` and `applied`; `secret_detected` and secret-redacted candidates are now auto-rejected, hidden from the actionable Inbox queue, and refused with `422` on approve.
- **Strict 6-reason owner approval allowlist:** `RuleSafetyGate` (checking all failing conservation reasons independently so approving one never waives another), the REST API, and the Inbox UI enforce the exact same allowlist (`modal_obligation_weakened`, `unconserved_url_or_domain`, `unconserved_endpoint`, `unconserved_command_or_flag`, `unconserved_path`, `synthesis_rejected`).
- **Cross-run deduplication & `owner_approved` settlement:** frontmatter-date-normalized deduplication runs before report rendering so identical candidates never pile up across runs or UTC midnight; open `quarantined` rows no longer re-dirty banks; and phase-scoped `owner_approved` overrides bypass watermarks, apply cleanly, and settle to `applied` atomically.

## [0.7.4] - 2026-12-28

### Added

- **`civyk-recall setup --skip-repo`:** updates user-home configs, hooks, Antigravity tool schemas, protocol blocks, and bundled skills without touching repository files.
- **Drift-aware `civyk-recall doctor` / `doctor --fix`:** `harnesses_and_schemas` now reuses the canonical `setup` planner to detect missing, changed, or outdated hooks, MCP configs, protocol blocks, Antigravity schemas, and bundled skills even when one Recall hook already exists, converging idempotently on `doctor --fix`.
- **Post-release public-path smoke test:** added `scripts/release/verify_public_release.sh <tag>` to verify published release archives, checksums/signatures, isolated `setup`, `doctor`, drift-healing `doctor --fix`, `upgrade --dry-run`, and GHCR image manifests.

### Fixed

- **`civyk-recall upgrade` now spawns the newly installed binary:** after swapping binaries and restarting the daemon, `upgrade` runs the *new* binary's `setup --skip-repo --yes --json` (bounded 30 s timeout, process-group kill on timeout, capped stderr capture, and `RECALL_INTERNAL_SUBPROCESS=1`) so newly added hooks and bundled skills apply on the first upgrade instead of running the old binary's in-process setup (falls back without `--skip-repo` when downgrading below `v0.7.4`).

## [0.7.3] - 2026-12-28

### Added

- **Multi-worktree routing & daemon responsiveness.** Added `routing::candidates_for` with byte-safe Windows verbatim/UNC path normalization, dirty-worktree `stale` / `index_fresh` reporting, caller-head `uploaded_tree` handling, lock-free daemon index snapshots, and bounded background `TreeCache` warmers (`MAX_QUEUED_TREE_WARMS=8`, 60 s timeout, cancel channel).
- **Richer code intelligence.** Added sparse multi-line `call_count` / `call_lines` (cap 32) keeping `GraphEdge` 16 B flat, Pass-2 edge dedup with trust upgrade, diff-hunk scoped `code_tests` (`depth <= 2` trusted BFS, hub damping, `inline_tests`), `warm_only: true` daemon RPC, and a fail-open Claude-only pre-commit advisory.
- **Memory ranking, `supersedes` & OR-fallback sessions.** Added atomic same-kind `brain_note(supersedes=[...])` (cap 16 with card/owner/restricted/cycle/`event` guards), deterministic gentle recency boost on MCP `search`, two-step CTE + Postgres OR-fallback `sessions` (`match_mode: "all"|"any"`), `artifacts` coercion, `completion_criteria` alias, `.md` + `global/` fallback in `show`, and opt-in turn-start decision reminders (`RECALL_DECISION_REMINDERS`, off by default).
- **Host-local audit & bundled skills.** Added `civyk-recall tools audit [--days <1..90>] [--provider <name>] [--md|--json]` (privacy-safe surface split, Recall-vs-builtin search ratio, unused tools, spool counts, local gate flags, and 1 s `GET /v1/version` probe). Embedded `recall-audit` and synced `civyk-recall-code` (12 core + conditional 13th `coord`) under a separate `.civyk-recall-bundled.json` manifest installed by `setup` / `onboard`.
- **Session-deduped `brain_start` & wider coordination (`v0.7.2`–`v0.7.3`).** Per-section 12 h session deduplication with slim continuations, `18,000`-char page budget, raw markdown `content[0].text`, `compact_brief=true` (`<= 3.5 KB`), `16 KiB` peer message bodies (migration `0113_coord_message_body_16k.sql` across live and archive tables), self-sent message exclusion, archived `ack`, `coord` MCP shim header auth + aliases, exact-span secret masking, `stage_state` v2, Stage Gate read-only shell ordering, and delta-only hooks.

### Fixed

- **`tools audit` `/v1/version` probe field mismatch.** Read `server_version` and `build_commit` (falling back to `version` and `commit`) so `civyk-recall tools audit` reports live server versions instead of `offline`.
- **Async MCP `roots/list` & CLI telemetry.** Replaced blocking `roots/list` handling with non-deadlocking async dispatch, byte-safe RFC 8089 `file://` URI parsing, safe branch `unknown_ref`, and lock-free `cli-*.jsonl` telemetry draining (`RECALL_INTERNAL_SUBPROCESS=1` skips helper subprocesses).

## [0.7.1] - 2026-12-27

### Added

- **3-layer section-level rule routing (`brain_start`).** Layer 1 delivers `sdlc#tests-and-checks` and `testing-self-review` directly on `Implement`, `Merge`, and `Release` stages with optional per-section `<!-- routing: stages=...; triggers=... -->` metadata. Layer 2 sends YAML-free section summaries (`summarize_rule_section`) with stage+task context and stage-aware TTL caching to `gemini-decision-2` using raw calibrated thresholds (`DECISION_SECTION_THRESHOLD=0.60` / `DECISION_DOMAIN_THRESHOLD=0.75`, no `* 0.5` scaling), active on `Merge` as well as medium/high stages, with improved lexical fallback. Layer 3 prepends a compact `Hard Constraints for This Task & Stage` guardrails box (preserved on `bundle_unchanged: true`), adds `selection_trace` JSON output, and tightens scoped-tests exit checklists.
- **Feature-first `v0.7.0` video course & showcase.** Published the 75-second overview video and 12-chapter feature-first Video User Manual (`U1–U8`, `O1–O3`, `W1`) in playlist `PLUdiy-8EikPI`, and refreshed `README.md` with `docs/assets/recall-v07-showcase.gif`.

### Fixed

- **Write-path decision model attachment on read-only secret mounts.** Server startup now reads `provider_secrets_read_dir()` instead of requiring the writable `RECALL_PROVIDER_SECRETS_DIR`, and shares one `build_decision_client` builder enforcing Google `paid_tier_verified` and default Decisions API endpoint resolution.
- **Handshake schema count alignment.** Updated `handshake.rs` expected migration count to match embedded migrations `0001..0112` (111 migrations, `0062` absent).

## [0.7.0] - 2026-12-26

### Added

- **Cross-OS 1-line installers & 5 client release targets.** Added `install.ps1` (Windows PowerShell, non-leaking function scope, `REG_EXPAND_SZ`-safe User PATH prepend) and `install.sh` (POSIX sh for macOS/Linux with `glibc >= 2.35` preflight, `fish`/`zsh`/`bash`/POSIX PATH persistence, and `/dev/tty` auto-onboard) with automatic SHA-256 verification, optional Sigstore Cosign verification (`-VerifyCosign` / `--verify-cosign`), and GitHub redirect fast-path latest resolution. Release archives now cover `windows-x64`, `macos-arm64`, `macos-x64`, `linux-x64`, and `linux-arm64` (built on Ubuntu 22.04: Ubuntu 22.04+, Debian 12+, Fedora 36+, RHEL 10+).
- **One-click Web UI sign-in tickets (`ewt_*`).** Added single-use 60-second in-memory sign-in tickets (`POST /v1/auth/browser-sessions/ticket` -> `POST /v1/auth/browser-sessions/exchange`) so `civyk-recall onboard` can open the web UI already signed in via `/#ticket=...` (stripped immediately from the URL bar, never logged or emitted in `--json`).
- **Guided, idempotent `civyk-recall onboard`.** Sets up either a local Docker Compose server stack (`~/.civyk/recall-server`, strictly separate from client `~/.civyk/memory`) with interactive sizing-tier selection (`solo`, `default`, `power`), live image pulls, optional `--worker` and `--lan-tls`, tuned `.env` preservation and Compose backups on re-run, same-host local enrollment, Docker Desktop start assistance, and WSL2 detection, or connects to an existing remote server (bare hostname normalization, saved-remote re-run default, credential reuse, auto-opened `/device?code=` approval), then registers the daemon service and wires detected coding agents. Supports `--non-interactive`, `--yes`, and `--json`.
- **Cross-OS daemon user service & reboot auto-start.** Added `civyk-recall agent daemon install|start|stop|restart|status|uninstall [--data-dir <dir>] [--json]` supporting Windows Task Scheduler (`\civyk-recall-daemon` via `conhost.exe --headless`, cleaning up legacy `civyk-recall-agent-daemon`), macOS `launchd` (`dev.civyk.recall-daemon`), and Linux `systemd --user` (`civyk-recall-daemon.service`). Always passes `--daemon-idle-ms 0` so the daemon stays resident through slow Docker/server starts, and inspects Docker Desktop `AutoStart`, `systemctl is-enabled docker`, `loginctl Linger`, and Compose `restart: unless-stopped`.
- **Lifecycle & diagnostics commands.**
  - `civyk-recall doctor [--json] [--fix]` inspects 6 checks (`version_match`, `server_auth`, `daemon_service`, `boot_autostart`, `harnesses_and_schemas`, `local_brain`) and repairs common issues with `--fix` (while preserving `doctor check|verify|heartbeat|lock`).
  - `civyk-recall upgrade [--version <tag>] [--verify-cosign] [--dry-run] [--json]` atomically swaps `civyk-recall`, `civyk-recall-daemon`, and the `brain` alias with SHA-256 verification, optional Cosign verification, and rollback on failure.
  - `civyk-recall uninstall [--purge-data] [--purge-server] [--yes] [--dry-run] [--json]` removes binaries and services while preserving client data and local server volumes by default (Tier 2 `--purge-data`, Tier 3 `--purge-server`).
- **Web UI First-Run Checklist.** Added a dismissible, RBAC-safe onboarding checklist on the Inbox screen backed by live SSE updates with zero new endpoints or polling.
- **Keyless Cosign signing of release `SHA256SUMS`.** After publishing and removing `image-*.tar.gz` assets from a release, `publish-images.yml` strips those lines from `SHA256SUMS`, signs the final file keyless with Sigstore (`SHA256SUMS.sigstore.json`), and uploads both assets.
- **Upgraded `v0.7.0` starter default rules (`rev: 3`, `coordination rev: 2`).** Added **Two-Profile Context Packets** (Execution/Handoff pointers + consumer verbatim-read-before-edit vs. fact-only Independent Review packets, with bounded intra-provider sub-agents skipping redundant multi-page `brain_start` re-drains while independent cross-provider peers still call `brain_start`) across `engineering-principles` and `coordination`, plus universal safeguards (no silent degradation, explicit resource caps, paid calls off by default, untrusted-text firewall, independent review for risky changes, live-state verification, effective-state verification, and clean bank boundaries).

### Changed

- **Canonical deploy security & cross-OS hardening.**
  - `deploy/tls/Caddyfile` blocks host-local tool-usage routes (`@tool_usage`) with `404` over the LAN proxy so telemetry stays loopback-only.
  - `deploy/docker-compose.yml` explicitly clears `RECALL_PROVIDER_SECRETS_READ_DIR: ""` on `jobs` and `worker` so only `server` holds the read-only view for in-process decision-model reranking while `worker` alone holds write access.
  - `deploy/docker-compose.tls.yml` and `deploy/.env.example` document `COMPOSE_PATH_SEPARATOR=:` so `COMPOSE_FILE=docker-compose.yml:docker-compose.tls.yml` works identically on Windows, macOS, and Linux.
- **Transactional multi-pass `setup` wiring.** Composes multiple managed instruction-file sections into a single receipted write per path while preserving pre-image backups, and refuses setup `--data-dir` inside a git worktree.

### Fixed

- **`/device?code=` query parameter handling.** Device approval links using `?code=` now prefill cleanly alongside `?user_code=`.
- **Reliability & performance hardening (migration `0112`).** Added worker claim tokens (`jobs.claim_token`) to prevent stale worker commits, durable vector dirty flags (`code_vector_trees.vector_dirty` with partial index) for reliable incremental embedding retries, and wiki draft retry scheduling (`wiki_uploads.failed_page_ids`, `draft_retry_after`, `draft_retry_count`).

### Upgrade notes

- Migration `0112` runs automatically on startup (additive columns and partial index). Take a `pg_dump` backup before upgrading.
- Re-sync your `deploy/` files with the updated `docker-compose.yml`, `docker-compose.tls.yml`, `tls/Caddyfile`, and `.env.example` (add `COMPOSE_PATH_SEPARATOR=:` if using the LAN TLS overlay on Windows).
- Update clients with `civyk-recall upgrade` (or re-run `install.ps1` / `install.sh`), then run `civyk-recall doctor --fix` to register/refresh the always-resident daemon service and verify boot auto-start.

## [0.6.2] - 2026-12-26

### Added

- **Conditional 13th `coord` MCP tool & SSE reconnect.** When `RECALL_COORDINATION_ENABLED=true`, `/mcp` exposes a compact `coord` tool alongside the 12 core tools (solo installs stay at 12 tools with 0 schema overhead). `civyk-recall coord watch` now reconnects via SSE `Last-Event-ID`, and lock checks use a fast-path.
- **Debounced Claude `Stop`/`SubagentStop` hooks & safe-pipe shell gate.** Global `~/.claude/settings.json` hooks capture chunked turn upserts via debounced `Stop`/`SubagentStop`, client builds stamp their commit SHA, and the shell gate supports safe-pipe commands.
- **New `/readyz` degraded causes & spool lifecycle commands.** `/readyz` surfaces `wiki_draft_failure`, `provider_circuit_open`, and `session_history_stale`. `civyk-recall agent status` checks `spool_dead` and duplicate scheduled tasks; `civyk-recall agent spool archive|retry` moves dead ops to `spool/archive-YYYY-MM` or requeues them into pending.
- **Parameterized Postgres memory settings.** Added `RECALL_POSTGRES_SHM_SIZE` (`512m`), `RECALL_POSTGRES_SHARED_BUFFERS` (`512MB`), `RECALL_POSTGRES_EFFECTIVE_CACHE_SIZE` (`1536MB`), `RECALL_POSTGRES_WORK_MEM` (`16MB`), and `RECALL_POSTGRES_MAINTENANCE_WORK_MEM` (`64MB`) to Compose and configuration docs.

### Changed

- **Slimmer `brain_start` pagination & compact hybrid `search` default.** Pages 2+ of `brain_start` omit repeated boilerplate. `search` now defaults to compact hybrid results (`explain=false`, `limit=20`) when bank embeddings exist unless explicitly lexical-only. `show(bank="global")` auto-prefixes record IDs, and `code_search` accepts bare directories plus `project`/`name` aliases.
- **Interactive MCP deadline raised to `10 s`.** `RECALL_MCP_INTERACTIVE_DEADLINE_MS` now defaults to `10000` (was `3000`).
- **Retention & mirror/vector maintenance.** Added delta caching for `git_mirror_flush`, full-loop vector garbage collection, `>30d` retention pruning for `job:%` withdrawn `wiki_refresh` rows, active-tail `usage_scan`, `tools_stats` canonicalization, and empty handoff rejection.

### Fixed

- **Full-system audit fixes (`#36–#50`, migrations `0109–0111`).**
  - Aligned real-time UI SSE dot-event names across server and web console.
  - Preserved `422` field-level write validation errors and added `brain_loop` field aliases.
  - Split `TreeCache` stamps by `extraction_gen` and per-repo state to prevent stale cross-repo cache hits.
  - Raised `wiki_refresh` CLI character budgets (`450K`/`2.4M`) and surfaced `partial_draft_failure`.
  - Expanded `SleepWorker` to a 20-batch drain with per-group fail-closed verdicts (`max_tokens=2048`) and a `synth:` cursor guard.

### Upgrade notes

- Migrations `0109–0111` run automatically on startup. Take a `pg_dump` backup before upgrading.
- Set `RECALL_POSTGRES_*` overrides in `.env` if sizing Postgres below or above the default 2 GB tier (see [Recommended Docker sizing](docs/operations.md#recommended-docker-sizing)).

## [0.6.1] - 2026-12-25

### Added

- **Local compaction & explicit `PreToolUse` stage gate (`RECALL_STAGE_GATE`).** Adds `<1 ms` local compaction detection and a high-risk `PreToolUse` stage gate enabled via `RECALL_STAGE_GATE=on` (or `<data-dir>/stage-gate`) with zero HTTP calls on the local check.
- **Per-session `bundle_sha256` rule dedupe.** Tracks delivered rule bundles per session (`bundle_unchanged: true` when unchanged) and automatically triggers `resync=true` after context compaction.

### Changed

- **Global `~/.claude/settings.json` hook wiring.** Moves Claude Code session-history and coordination hooks to user-global `~/.claude/settings.json` to eliminate duplicate double-firing across project configs.
- **Calibrated rule-card filtering & coordination hardening.** Tightens decision-model rule-card filtering and hardens coordination identity and lifecycle handling.

## [0.6.0] - 2026-12-25

### Added

- **Coordination v2 (`0108_coord_v2_identity_lifecycle.sql`).** Hardens session identity, ownership, fencing, and lifecycle transitions for cross-agent coordination.
- **Real-time SSE EventBus.** Streams live updates across the web UI and coordination endpoints.
- **Stateless MCP session-token binding.** Binds stateless MCP requests cleanly without relying on sticky session state.

### Upgrade notes

- Migration `0108_coord_v2_identity_lifecycle.sql` runs automatically on startup.

## [0.5.7] - 2026-12-25

### Added

- **Sleep Stage 6 closed-loop archival.** Automatically archives closed loops after a 14-day grace period.
- **Delta `code_embed` with per-repo debounce.** Debounces incremental code embedding updates for 30 s per repository.
- **`snapshot_rev` tracking.** Adds `snapshot_rev` to track incremental index snapshot revisions cleanly.

## [0.5.6] - 2026-12-25

### Added

- **Dual Google Gemini provider support (`gemini-decision-2` + `gemini_v1beta`).**
  - `kind = 'decision'` (`gemini-decision-2` against `POST https://generativelanguage.googleapis.com/v1beta/decisions` using `x-goog-api-key` and `"input"` — zero output tokens, calibrated `0.00–1.00` probabilities) powers fast `brain_start` rule-card reranking behind a `1,200 ms` deadline, secret screening, paid-tier gating, and a `600 s` / `512`-entry TTL cache.
  - `kind = 'api'` (`dialect = 'gemini_v1beta'`, e.g. `gemini-3.5-flash-lite` against `:generateContent`) supports text-generation roles and rerank fallback. Both enforce `paid_tier_verified = true`.
- **Read-only provider-secret mount on `server` (`RECALL_PROVIDER_SECRETS_READ_DIR`).** Allows `server` to read decision-model keys in-process while keeping key writes sealed to `worker` (`RECALL_PROVIDER_SECRETS_DIR` stays unset on `server`).
- **Stored record secret-screening state (`0106_records_screen_state.sql`).** Adds `screen_version` and `export_withheld` columns plus a `BEFORE UPDATE` trigger resetting `screen_version = 0` on direct content changes, cutting `/v1/tenants/{t}/graph/clusters` scans dramatically.
- **Compacted default starter rules (`rev: 2`) & starter-slug stage matching.** Updates all default starter rule cards (`docs/default-rules/`) for the Mandatory Stage Protocol, read-only `/mcp` code tools, doc-sync closeout, and post-release cleanup, and updates stage matching for both starter and custom rule slugs.

### Fixed

- **Stage 5 Sleep monorepo suffix check.** Recognizes subpackage-relative paths (`tests/helpers/...` → `apps/api/tests/helpers/...`) so Sleep no longer falsely flags monorepo records as conflicts.
- **Fresh-context review hardening (19 fixes).** Fixed SQL rule wildcard filtering, raw-text SHA-256 receipt hashing, owner-only `0600` receipt writes (`private_io`), comma-containing closeout artifact joining, clean-HEAD short-circuit guards for file-text search, timeout cooldown guards, `sleep_worker` clean-bank skipping, latest-wins upload coalescing, lazy snapshot loading, valid-JSON closeout reminders in `content[1]`, `outbox` cache tenant scoping/bounds, `rule_compiler` sentinel bounds, and expired channel-cooldown pruning.

### Upgrade notes

- Migration `0106_records_screen_state.sql` runs automatically on startup.
- Update `deploy/docker-compose.yml` to add `RECALL_PROVIDER_SECRETS_READ_DIR: /var/lib/civyk-recall/providers` and the read-only `- providers:/var/lib/civyk-recall/providers:ro` mount on `server` if using `gemini-decision-2` for `brain_start` reranking.

## [0.5.5] - 2026-12-25

### Added

- **Staged Mandatory Protocol (`brain_start(task, stage, cursor, resync, artifacts)`).** Scopes delivered rule cards by workflow stage (`read`, `plan`, `implement`, `verify`, `build`, `deploy`, `release`, `merge`, `closeout`), returns `next_cursor` for zero-truncation pagination, enforces `closeout_required` reminders, and bridges delivered cards into `rule-check/sessions/`.
- **Compact SessionStart hook (`~450` B) & user-global protocol injection.** Replaces the verbose 12-slot SessionStart dump with a compact protocol pointer (set `CIVYK_RECALL_LEGACY_FULL_RULE_DUMP=1` for legacy mode); `civyk-recall setup` merges the protocol block into detected agent instruction files (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, etc.).
- **CLI staged start (`civyk-recall start --stage ...`).** Bridges delivered rule receipts into `rule-check` automatically.

### Changed

- **Read-only `/mcp` `code_status`.** `code_status(action="reindex")` is CLI/UI-only on `/mcp` so MCP code intelligence stays read-only within the 12-tool `<= 10,000`-byte budget.

## [0.5.0] - 2026-12-20

### Added

- **Multi-provider reliability & local LLM support.** Added local OpenAI-compatible API provider presets (LM Studio, Ollama), automatic Sleep and health hardening, and cleaner UI state handling across Inbox, Records, and Memory Map.

## [0.4.5] - 2026-12-20

### Added

- **Local and remote API provider presets with stale-chunk recovery.** Adds API provider configuration for Ollama/LM Studio/OpenAI-compatible endpoints and automatic stale-chunk recovery.

## [0.4.4] - 2026-12-19

### Changed

- **`RECALL_MEMORY_AUTO_EMBED=true` default.** Enables server-side query embedding for memory searches out of the box when the local ONNX model is available.

## [0.4.3] - 2026-12-19

### Added

- **4-layer Strategic Design Gate (`rule-check brief`).** Enforces structured pre-edit solution briefs across coding agents and updates the default starter rules (`docs/default-rules/core.md`, `docs/default-rules/engineering-principles.md`).
- **Tenant-wide `GET /v1/tenants/{tenant}/records` (migration `0100`).** Adds tenant-wide paginated record listing with a composite `(tenant_id, updated_at)` index and browser-session CSRF allowlist support.
- **Weekly commit-gated auto `wiki_refresh` (migration `0101`).** Automatically queues `wiki_refresh` weekly only when new commits land after `refreshed_commit_sha`, and adds **Run wiki refresh** buttons in the **Wiki** and **Code** screens.
- **Code search mode selector & clickable next steps.** Adds a search mode picker (`symbols` / `semantic` / `code` / `definition`) and clickable next-step buttons in **Code**.
- **Session-scoped in-memory SWR cache (`useResource`).** Adds a bounded 64-entry, 60s LRU cache scoped to `sessionEpoch` (cleared on sign-in, sign-out, or tenant switch) shared across **Graph**, **Clusters**, and **Density** lenses for instant tab switches with zero duplicate requests.

### Changed

- **Batched `/v1/tenants/{tenant}/graph/clusters` reads.** Replaced sequential per-bank queries and scans with batched metadata queries and a single scoped skeleton scan (building per-bank skeletons in `spawn_blocking` to preserve isolated counts), fixing `503 graph_timeout` on larger multi-bank tenants (~10× faster warm reads) and eliminating the 10-second stall on the **Density** lens.
- **60s browser-session touch throttle & quieter `wiki_refresh`.** Reduces write churn on active browser sessions and suppresses no-op refresh noise.
- **Release UI build embeds committed `/evals` benchmark runs.** Updated `scripts/release/build.sh` to mount the full repository root during the UI build.

### Fixed

- **UI flickering across Records, Review, and Memory Map.** Eliminated pulsing 6-row table skeletons on map lenses, preloaded the Graph renderer in parallel with `/graph`, kept constant container height during layout, and suppressed label churn until settle.
- **Antigravity session title extraction.** Skips XML wrapper lines when deriving session titles, falling back to assistant prose or tool-run summaries.

### Upgrade notes

- Migrations `0100` (`records_tenant_updated_idx`) and `0101` (`wiki_uploads.refreshed_commit_sha`, `refreshed_at`) run automatically on startup.
- Take a `pg_dump` backup before upgrading as standard practice.

## [0.4.2] - 2026-12-19

### Fixed

- **Docker Compose loopback HTTP browser-session sign-in (`403 browser_session_https_required`).** Fresh Docker Compose installs reached at `http://127.0.0.1:7878` without a TLS proxy route traffic through Docker's bridge NAT gateway (e.g. `172.18.0.1`), which previously failed the loopback peer check on sign-in. Added `RECALL_LOOPBACK_HTTP_PEERS` (empty by default for bare-metal runs; set to `172.16.0.0/12,192.168.0.0/16,10.0.0.0/8,fc00::/7` in the server container image, override with `none` to require direct loopback peers). Strict loopback `Host`/`Origin`, `Sec-Fetch-Site: same-origin`, no-proxy-header, and `https://` `RECALL_PUBLIC_URL` protections remain enforced.

## [0.4.1] - 2026-12-18

### Added

- **Default generic starter rules on fresh installs.** Fresh `database_first` tenants automatically seed generic starter rules (`core` `[C1]`–`[C8]`, `_conduct-digest` routing map, and 5 topic cards: `recall-workflow`, `engineering-principles`, `sdlc`, `security-and-nfr`, `rule-governance`) in `global`, injected into `/start` packets. Set `RECALL_SEED_DEFAULT_RULES=false` to keep fresh `global` banks empty; existing and git-governed brains remain untouched (`docs/default-rules/`).
- **Native wiki generation in MCP & CLI.** Added native `plan`, `page_context`, `save_page`, and `generate` wiki workflows across `code_context` (`action="wiki"`) and `civyk-recall code wiki` for deep repository wiki generation, linting, and database upload.

### Changed

- **Zero-warning builds & Web UI bundle splitting.** Resolved Rust/clippy warnings, upgraded `jsdom` to `27.4.0` (removing npm deprecation warnings), and added Vite vendor chunking + lazy route loading so every build completes cleanly with 0 warnings.

## [0.4.0] - 2026-12-18

### Added

- **12-tool unified MCP surface (`<= 2,500` tokens).** Consolidated `brain_start`, `brain_note`, `brain_loop`, `search` (failure-fix lookup, hybrid search, and `explain`), `show`, `sessions`, `profile`, and 5 `code_*` tools with trigger-first tool descriptions and optional cross-provider `coord` tools.
- **Autopilot Sleep consolidation (`brain sleep`) & 30-day Undo.** 7-stage deterministic memory consolidation engine with Quotient-DAG M:N atomic merge/supersession, `RuleSafetyGate`, Inbox Sleep digests, and one-click 30-day Undo.
- **DB-first bank write path & `<250`-token Hot Handoffs.** Single transactional database write path for project and `global` banks, durable outbox mirroring for git-governed banks, offline spooling, and compact `brain handoff` packets across **6 coding providers** (Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, Windsurf).
- **Streamlined 5-hub Solo UI & HttpOnly cookie + CSRF auth.** Redesigned web console (`Inbox`, `Records`, `Sessions`, `Code`, `Usage` + 15 collapsible Advanced routes), Quick Capture drawer, command palette (`Ctrl+K`), multi-tab CSRF, and strictly host-local 90-day `/usage` analytics.
- **Pre-seeded offline ONNX embeddings & single-stage Dockerfile.** Published Compose images bundle SHA-256 `all-MiniLM-L6-v2` weights offline (`RECALL_MODEL_DOWNLOAD=false`), split worker execution (`ProviderFree` vs `Synthesis` `--profile worker`), and add tmpfs gate template acceleration.
- **v0.4 16-chapter `2560x1440` YouTube course & Hero Launch Video.** Published the 72s OpenMotion Hero overview (`https://youtu.be/0Z-z9DWzRdA?list=PLUdiy-8EikPI`) and 16 captioned chapters (`PLUdiy-8EikPI`).

### Upgrade notes

- Take a backup (`pg_dump`) first and raise `RECALL_POSTGRES_MEMORY` if running larger multi-bank indexes (compose defaults updated cleanly; migrations 0097–0099 run on startup).

## [0.3.2] - 2026-12-15

### Added

- **Semantic code search & opt-in memory query embedding.** When enabled, the `code_embed` background job (every `RECALL_CODE_EMBED_EVERY_SECS`, default 600 s) computes local `all-MiniLM-L6-v2` embeddings for uploaded code symbols in PostgreSQL (`code_symbol_vectors`, migration 0095), enabling `code_search` (`action="semantic"`) and `code_symbol` (`action="similar"`). Setting `RECALL_MEMORY_AUTO_EMBED=true` also embeds omitted-channel memory search queries on the server.
- **Synthesized `code_wiki` answers (`wiki_ask`).** Asking `code_wiki` with `mode="answer"` or `mode="deep"` routes through the `wiki_ask` worker role when `--profile worker` has an active provider, returning citation-verified answers and falling back cleanly to cited `rag` retrieval with a `wiki_llm` degraded note otherwise.
- **Antigravity & Cursor skill sync + database-backed MCP skills.** `brain skills sync` supports `--target antigravity` and `--target cursor`, and `/mcp` serves skills stored in the database (`GET/PUT/DELETE /v1/tenants/{tenant}/skills`, migration 0096) alongside git-mirrored `global` banks.
- **Codex session capture & query alias.** `civyk-recall init` wires Codex session capture hooks, and `search` accepts query aliases cleanly.
- **PostgreSQL compose tuning variables.** Added `RECALL_POSTGRES_SHARED_BUFFERS` (default `512MB`) and `RECALL_POSTGRES_EFFECTIVE_CACHE_SIZE` (default `1536MB`) in `deploy/docker-compose.yml`.

### Changed

- **Automatic learned-facts mining.** `RECALL_LEARNED_FACTS_EVERY_SECS` defaults to `3600` (hourly), mining failure-then-fix pairs from session history without remote LLM calls.

### Upgrade notes

- Take a backup (`pg_dump`) first. Migrations 0095 and 0096 run automatically on server start.

## [0.3.1] - 2026-12-14

### Added

- **A fresh install works out of the box.** With a signed-in machine and nothing else, `brain_start`,
  a first `brain_note` and a `brain_find` work: no bank to create, no git repository, no local
  checkout. The shared banks of a fresh server are stored in its database. The first start packet,
  destination or search without a bank seeds a shared `global`; a note written from a repository
  folder goes to `project:<folder>`, created by its first note (unscoped write or admin key, a
  valid slug, at most 200 such banks); any other note goes to `global`. Every user of the tenant
  reads them, and preferences and the profile stay in each user's private `user:<handle>`.
- **Provisioning mode** per tenant (`unset`, `governed`, `database_first`), read with
  `GET /v1/tenants/{tenant}/provisioning` and set by an unscoped admin key with `PUT`.
- One write path for every database-stored bank (note, loop open, update and close, supersede),
  with screening, durable receipts, revision history and an audit row naming the actor.
- Operations guide sections: Shared banks in the database, Provisioning mode, Moving a
  database-stored bank to git, and Changing the PostgreSQL image.

### Changed

- `civyk-recall start`, `note`, `find`, `loop` and `supersede` and the agent tools `brain_start`,
  `brain_find`, `brain_note` and `brain_loop` are answered by the server when there is no local
  brain. A local brain you configured but that cannot be found keeps its error and sends nothing
  to the server.
- The plain `search` tool always queries the server. Where the tenant's `global` is stored in the
  database, its `bank` argument is optional: it searches the project bank named by its `project`
  argument when that bank exists and you may read it, else `global`. To search the working folder's
  project without naming it, use `brain_find`.
- The compose file pins the `postgres` image by digest instead of the floating `pg16` tag.
  `RECALL_POSTGRES_IMAGE` still overrides it.
- Moving a database-stored bank to git is not direct: `mirror add` refuses it. The operations guide
  gives the workaround.

### Fixed

- On a fresh install with no local brain, the first `brain_start`, note and find failed (no
  writable bank, and the brain verbs needed a local checkout). They now work as described above.

### Upgrade notes

- Take a backup first. Existing installs are marked `governed` at upgrade and keep their behaviour:
  nothing is seeded, no bank is created on first use, and notes still need a project.
- Migration 0094 takes brief exclusive locks on `banks` and `tenants` under a 5 s lock timeout.
  Restart the whole stack (`docker compose up -d`). If the server log reports a lock timeout for
  0094, nothing was applied: start the server again.
- The compose file now pins the `postgres` image by digest, so `docker compose pull` no longer moves
  it. If you change the image and your database logs `collation version mismatch`, rebuild the
  affected indexes and refresh the collation version as described in
  [Changing the PostgreSQL image](docs/operations.md#changing-the-postgresql-image).
- Rolling back past 0094 loses database-stored shared banks; export them first
  ([Operations](docs/operations.md#downgrade-or-rollback)).

## [0.3.0] - 2026-12-14

### Added

- **Cross-agent coordination for Claude Code, Codex and Antigravity.** `civyk-recall init` now wires
  coordination hooks (`civyk-recall hook coord`) for the three agents. They register each session,
  report unread peer messages and open conflicts as counts and ids, and refuse a file edit under a
  peer's lease. Claude Code gets session start, prompt submit, pre-tool-use and session end; Codex
  gets the first three; Antigravity gets session start, pre-invocation and pre-tool-use (its `Stop`
  is never used). `--no-coord-hooks` leaves them out.
- **Machine opt-in.** `civyk-recall coord enforce on|off|status [--all]`. Turning coordination on
  takes two steps: the server setting `RECALL_COORDINATION_ENABLED=true`, then `coord enforce on` on
  each machine. Until a machine opts in, its hooks, `rule-check` and the release scripts make no
  coordination request. Once opted in they fail closed when the server cannot be asked.
  `coord enforce status` also names coordination hooks wired in Codex that Codex has not yet been
  told to trust.
- **Lease guard in `rule-check ask`.** `push`, `deploy` and `migration` are refused on a peer's
  lease or an open conflict. `--stdin-refs` checks every branch a push updates, and the check counts
  a lease as yours only when the server confirms the holder from the session token.
- `civyk-recall coord release-gate` for scripts, and `coord watch`, a bounded poll for unread
  messages, open conflicts and lease changes.
- **Daemon heartbeats.** `civyk-recall agent daemon` keeps coordination sessions alive in the
  background, tied to the agent's own process, with no requests while coordination is off.
- **Screens.** The Health page has a Coordination panel with the active leases and an admin Force
  release. The Inbox lists open conflicts under Needs a decision (award to one session, or dismiss)
  and shows peer messages read-only. The Sidebar's Inbox count includes open conflicts.
- `brain start` adds a short Coordination section (counts, ids and resource tags, never peer text)
  while the server has coordination on.
- New guide, [Cross-agent coordination](docs/coordination.md), with the two steps, wiring, limits
  and a short walkthrough. The `coord` MCP tool, the `coord`, `hook coord` and `rule-check`
  commands and the new client settings (`RECALL_COORD_HOOKS` and others) are documented.

### Changed

- Coordination is no longer called a preview. It is still off by default.
- `civyk-recall init` prints two notes for you to act on: Codex runs new hooks only after you trust
  them with `/hooks`, and a new project file such as Claude Code's `.mcp.json` is untracked in git.
- A coordination session belongs to the agent's own process, found by walking up from the hook to
  the nearest process named like the provider's agent; without one, hook activity keeps it alive.
- Open conflicts are dismissed when their sessions end. A session the server marked stale registers
  again as a new generation (`<id>.gen2`) on its next hook.
- Antigravity is recognised as a provider and reports its model promptly. The Inbox shows an empty
  state for peer messages.

### Fixed

- Sessions no longer end early because they were tied to the short-lived process that ran the hook.
- Wiki drafting no longer fails on large pages. A CLI provider now declares its input limit (Codex:
  1,000,000 characters), the wiki prompt is trimmed to fit the first provider that will be tried,
  and a prompt that is still too large skips that provider without starting it. A failed CLI call
  logs a short reason code (`input_too_large`, `auth`, `rate_limited`, `model_unavailable`,
  `read_only_fs` or `unknown`), never the CLI's raw output.

### Upgrade notes

- Three migrations, 0091 to 0093, add the coordination tables and run when the server starts, even
  with coordination off. Coming from 0.2.0, 0092 and 0093 are new. 0092 rewrites the coordination
  tables' Windows path keys: release or let expire any lease on a network (UNC) path first. 0093
  adds four columns to the messages table under a 5 s lock timeout. All only add; take a backup
  first. Rolling back means restoring that backup with the previous server image. See
  [Operations](docs/operations.md#upgrade).
- Nothing changes on a machine until its owner runs `civyk-recall coord enforce on` and the server
  has `RECALL_COORDINATION_ENABLED=true`.
- The pre-tool-use hook checks file-edit tools, not shell commands: a shell write into a leased path
  is not refused. The push, deploy and migration checks are the enforcement point.

## [0.2.0]

### Added

- **Cross-agent coordination (preview, off by default).** The `coord` MCP tool, the
  `civyk-recall coord` commands and the `/coord` REST routes let live agent sessions from different
  providers see each other, take leases on shared resources (fencing tokens), announce intents and
  send each other messages. Turn it on with `RECALL_COORDINATION_ENABLED=true`; while it is off the
  tool is listed and its calls answer `coordination_disabled`.
- **Antigravity session history.** `civyk-recall init --agent antigravity` adds Stop and
  SessionStart hooks that save each Antigravity conversation to your session history, like Claude
  Code and Codex sessions. Only your prompts and the model's replies are kept; thinking, tool
  arguments and tool output are not.
- `civyk-recall rule-check antigravity add|remove` installs or removes the Antigravity
  SessionStart hook that loads your rule cards at the start of a session.

### Changed

- `civyk-recall init` writes the Antigravity MCP entry to `~/.gemini/config/mcp_config.json`.
- Code content garbage collection reads only blobs noted as possibly unreferenced, and records
  without a vector have a partial index, so both scheduled jobs do far less work.

### Fixed

- The daemon uploads the committed head of every reported checkout, so idle repositories no longer
  leave wiki pages without a source stamp.
- Agent channels close with a close frame when the server stops.

## [0.1.0]

First public release.

### Added

- **Server images** `ghcr.io/civyk-official/civyk-recall-server` and
  `ghcr.io/civyk-official/civyk-recall-worker`, signed with cosign (keyless), and a Docker Compose
  deployment with PostgreSQL (pgvector), the `server`, `jobs` and `ops` services, an optional
  `worker` profile for model-backed jobs, an optional `paradedb` profile and an optional Caddy TLS
  overlay. The worker image bundles the Codex and Gemini CLIs; Claude Code is installed with npm
  on the worker's first start, into the `cli-tools` volume.
- **Windows client**: `civyk-recall` (command line, also answers as `brain`) and
  `civyk-recall-daemon` (indexes working trees, uploads them and keeps the reverse channel to the
  server), published on GitHub Releases with `SHA256SUMS`.
- **Shared memory for coding agents**: banks (`global`, `project:`, `user:`, `harness:`,
  `scratch:`, `code:`), read sets per key, governed banks written through to git, and the
  `start`, `find`, `show`, `note`, `loop`, `supersede` and `propose` verbs.
- **Hybrid retrieval**: exact, lexical (BM25F), file, semantic (local embeddings) and temporal
  channels fused by reciprocal-rank fusion; exact and lexical by default.
- **Write-path defense**: credential-shaped text is refused and approval claims or instructions to
  agents are held for review before anything is stored.
- **Code intelligence**: one index per repository uploaded by the daemon and answered by the
  server: search, symbols, files, architecture, git history, quality, context, tests, explore,
  wiki and configuration.
- **One MCP server**, `civyk-recall`, at `/mcp` (and on stdio through `brain mcp`), with the
  memory tools and the `code_*` tools. MCP protocol versions 2026-07-28 (stateless), 2025-06-18 and
  2025-03-26.
- **`civyk-recall init`** wires Claude Code, Codex, Gemini CLI and other agents to the server, with
  a plan you review and approve by hash before anything is written.
- **Operations**: `/healthz`, `/readyz`, `/metrics`, a tenant status page, scheduled daily
  backups with retention, `backup` and `restore` commands, and rebuild of governed banks from git.
- **Paid model calls off by default**, behind one switch with per-run and per-day caps and an
  append-only spend ledger.

### Deprecated

- The separate code endpoint `/mcp/code`. Use the `code_*` tools on `/mcp`. The unlisted tools
  `code_symbols`, `code_changes` and `reindex` are still answered for one release.

[Unreleased]: https://github.com/civyk-official/civyk-recall/compare/v0.7.10...HEAD
[0.7.10]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.10
[0.7.9]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.9
[0.7.8]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.8
[0.7.7]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.7
[0.7.6]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.6
[0.7.5]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.5
[0.7.4]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.4
[0.7.3]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.3
[0.7.1]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.1
[0.7.0]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.7.0
[0.1.0]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.1.0
