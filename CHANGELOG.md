# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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
