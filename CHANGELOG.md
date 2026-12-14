# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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

[Unreleased]: https://github.com/civyk-official/civyk-recall/compare/v0.1.0...HEAD
[0.1.0]: https://github.com/civyk-official/civyk-recall/releases/tag/v0.1.0
