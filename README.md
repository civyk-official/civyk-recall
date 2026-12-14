# Civyk Recall

[![License: Proprietary](https://img.shields.io/badge/License-Proprietary-red.svg)](LICENSE)
[![MCP Compatible](https://img.shields.io/badge/MCP-Compatible-purple.svg)](https://modelcontextprotocol.io/)
[![Images: GHCR](https://img.shields.io/badge/images-ghcr.io-blue.svg)](https://github.com/orgs/civyk-official/packages?repo_name=civyk-recall)
[![Sigstore](https://img.shields.io/badge/Sigstore-signed-blue.svg)](https://sigstore.dev/)

**Cross-vendor coordination and one shared memory for AI coding agents.** Claude Code, Codex and
Antigravity sessions working on the same repository see each other, claim files, branches and
deploys, and message each other. Every agent reads and writes the same memory, on a server you run.

**Works with:** coordination: Claude Code, Codex and Antigravity. Memory and code tools: those three
and Cursor, GitHub Copilot, Gemini CLI, Windsurf, Cline and the other agents `init` sets up (21
written for you, 6 more by a pasted snippet), and any MCP client.

![Cross-vendor coordination demo: Codex CLI takes a lease on src/**, Claude Code's edit is refused before it happens, and the active lease shows in the web UI](docs/assets/coord-demo.gif)

*Live run on Windows: Codex CLI leases `src/**`, Claude Code's edit on `src/cart.py` is refused before it happens by the `PreToolUse` hook, and the active lease appears in the web UI.*

______________________________________________________________________

## Why civyk-recall

1. **Agents from different vendors coordinate.** Claude Code, Codex and Antigravity sessions on one
   repository list each other, take leases on files, branches and deploys, send each other messages,
   and report conflicts that a person decides in the web UI (award to one session, or dismiss). A
   file edit under another session's lease is refused before it happens, and a push to a branch
   another session holds is refused. Tested with one real session of each agent on one repository
   on Windows. Off by default; it takes two steps to turn on.
   [Cross-agent coordination](docs/coordination.md)
2. **One memory for every agent, whatever the vendor.** `civyk-recall init` writes the MCP entry for
   21 agents and prints a paste-in snippet for 6 more ([the list](docs/commands.md#civyk-recall-init)). Notes, decisions and unfinished work live on one self-hosted server, shared
   across machines and with everyone who uses that server. A fresh install needs no setup: from a
   repository folder, the first note goes to a shared project bank named after the folder, and the
   next session finds it. [Installation](docs/install.md#your-first-note)
3. **Agents start with context.** `brain_start` gives an agent a token-budgeted start packet for its
   task: the rules that apply, open loops, current records and your profile. Loops keep unfinished
   work in view, with an owner, a review date and a trigger, until they are closed with evidence.
4. **Structural code intelligence from a local index.** The daemon parses your working trees on your
   machine: 11 programming languages plus JSON, YAML, TOML, XML and Markdown
   ([the table](docs/how-it-works.md#the-code-index)). Agents ask for symbols, callers, impact, dead code, duplicates, circular dependencies,
   tests to run and context packs. The server never sees a working tree; only the extracted
   structure of committed trees is uploaded. [How it works](docs/how-it-works.md)
5. **A write defence that needs no model call.** Credential-shaped text is refused, and text that
   claims approvals or gives orders to agents is held for review. Writing and searching memory make
   no remote model call. [Security model](docs/security.md)
6. **Your data stays with you.** The server runs in Docker on your host, publishes on loopback by
   default and sends no telemetry. Banks bound to a git repository rebuild from git if the database
   is lost. No paid model call is made unless you switch paid calls on.

**Measured:** on 100 held-out LongMemEval-S questions, mean accuracy 91.0% over two passes, with no
remote LLM call when memory is written (Claude Sonnet 5.5 answering, Claude Haiku 5.5 judging).
Method and the other results: [Benchmarks](#benchmarks).

> **Limits**
>
> - The client and daemon run on Windows x64 only. The server needs Docker with Compose 2.24 or
>   later.
> - Proprietary licence: free for personal, non-commercial use; commercial use needs a per-seat
>   licence ([Licence](#licence)).
> - Coordination is off by default: set `RECALL_COORDINATION_ENABLED=true` on the server, then run
>   `civyk-recall coord enforce on` on each machine. Codex runs the hooks only after you trust them
>   with `/hooks`. The edit hook checks file-edit tools, not shell commands; the push, deploy and
>   migration checks are where coordination is enforced.
> - Model-drafted content (consolidation and wiki drafts) needs the optional `worker` profile and a
>   signed-in provider; paid providers also need the paid switch on.
> - Code search is structural and lexical, not semantic yet.

## Get started in three steps

1. [Start the server](#1-start-the-server) with Docker Compose and issue an admin key.
2. [Install the Windows client](#2-install-the-windows-client) and check its checksums.
3. [Sign the machine in and wire your agents](#3-sign-the-machine-in-and-wire-your-agents), then ask
   an agent to call `brain_start`.

The full walkthrough, with other machines, HTTPS and the code daemon, is in
[Installation](docs/install.md).

______________________________________________________________________

## What it is

One server holds what your agents learn, decide and leave unfinished, and what they need to know
about your code. Every agent on every machine reads and writes the same memory through MCP, the
command line or a web UI.

civyk-recall has five parts:

- **A server in containers.** `civyk-recall-server` runs from Docker images with PostgreSQL 16
  and pgvector. It answers REST under `/v1`, MCP at `/mcp`, the web UI at `/`, and `/healthz`,
  `/readyz` and `/metrics`. Background jobs, the availability probe and daily backups run beside
  it in the same compose stack.
- **A Windows client and daemon.** `civyk-recall.exe` is the command line on a developer machine.
  `civyk-recall-daemon.exe` indexes your working trees locally, uploads what it extracted, and
  answers code questions about your checkout over a reverse channel to the server.
- **MCP tools.** Agents connect to one MCP server named `civyk-recall`. It lists the memory tools
  (`search`, `show`, `sessions`, `profile`, `known_fix`), the `coord` tool for cross-agent
  coordination (off by default) and 13 code tools named `code_*`
  (`code_search`, `code_symbol`, `code_explore`, `code_context` and the rest). The local stdio
  entry adds the memory verbs `brain_start`, `brain_find`, `brain_show`, `brain_note`,
  `brain_loop`, `brain_status` and `brain_help`.
- **A web UI.** Inbox and Review, banks, records, loops, search, a memory map, code repositories
  and wiki, health, jobs, spend, users, keys and audit.
- **A CLI.** `civyk-recall` signs a machine in, wires your agents, runs the code tools over a
  working tree and reads and writes memory. The same executable also answers as `brain`.

______________________________________________________________________

## All features

- **One memory for every agent.** Claude Code, Codex, Cursor, Antigravity and other MCP clients
  share one store. A note one agent writes is found by the next, on any machine signed in to the
  server. Every MCP client gets the memory and code tools; session history and coordination also
  need the hooks, which `init` wires for Claude Code (session history, coordination), Antigravity
  (both) and Codex (coordination only).
- **Start packets.** `brain start --task "..."` gives an agent a token-budgeted brief for its task:
  the rules that apply, open loops, current records, your profile and, once the learned-fixes job
  is on (it is off by default), the fixes learned for this repository.
- **Banks with clear ownership.** Memory lives in banks: `global`, `project:<slug>`,
  `user:<handle>`, `scratch:<name>`, `harness:<name>` and one `code:<repo-id>` bank per repository.
  A bank's read set decides what one query searches.
- **Git as the source of truth where you want it.** A governed bank is bound to a git repository:
  a write is committed and pushed first, and the database rows are derived from git. If the
  database is lost, those banks rebuild from git.
- **Loops for unfinished work.** Open a loop with an owner, a review date and a trigger; close it
  with evidence.
- **Code intelligence.** Symbol search, callers and references, impact analysis, dead code,
  duplicates, circular dependencies, test selection and token-budgeted context packs, found by
  exact, text, file-path and structural queries over the symbol index (there is no meaning-based
  ranking yet: `code_search` `semantic` and `code_symbol` `similar` return an empty list with a
  degraded note). It also serves the code wiki an agent has committed under `memory/deep-wiki/`
  (retrieval with citations; the product does not write or answer from it on its own). It is
  served from your working tree when your machine is online and from the last upload when it is
  not.
- **Cross-agent coordination (off by default).** Claude Code, Codex and Antigravity sessions on
  one repository see each other, take leases on shared resources (a deploy, a branch, a set of
  files), announce intents and send each other messages. A hook refuses a file edit under a peer's
  lease; the push, deploy and migration checks are where it is enforced. It takes two steps to
  turn on: the server setting `RECALL_COORDINATION_ENABLED=true`, then
  `civyk-recall coord enforce on` on each machine. See [Cross-agent coordination](docs/coordination.md).
- **Learned fixes (off by default).** `known_fix` returns the fix that ended the same failure in
  earlier sessions. The job that mines your sessions for fixes runs only when you set
  `RECALL_LEARNED_FACTS_EVERY_SECS`; a fresh install has none.
- **Session history.** Your finished Claude Code and Antigravity sessions (the agents `init` wires
  session-history hooks for) are stored privately for you to list, search and read. `init` wires no
  session-history hook for Codex, Cursor or other MCP clients.
- **Write-path defense.** Credential-shaped text is refused, and text that claims approvals or
  gives orders to agents is held for review instead of stored.
- **No paid model calls by default.** Every paid model call is behind one switch, off by default,
  with per-run and per-day caps and a spend ledger. Writing memory makes no remote LLM call.
- **Operable.** Readiness with named causes, Prometheus metrics, a daily backup with retention,
  hardened containers (non-root, read-only root filesystem, no capabilities) and an incident
  runbook.

______________________________________________________________________

## Architecture

```mermaid
flowchart LR
  subgraph dev["Developer machine (Windows)"]
    agent["AI coding agent<br/>(Claude Code, Codex, Cursor, ...)"]
    shim["brain mcp<br/>(stdio entry)"]
    cli["civyk-recall CLI<br/>(also: brain)"]
    daemon["civyk-recall-daemon<br/>indexer and watchers"]
    wt[("working trees")]
  end
  subgraph host["Server host (Docker compose)"]
    server["server<br/>REST /v1, MCP /mcp, web UI, /metrics"]
    jobs["jobs<br/>embeddings, mirror pulls, retention"]
    ops["ops<br/>readiness probe, daily backup"]
    worker["worker (opt-in)<br/>model passes"]
    pg[("PostgreSQL 16<br/>pgvector")]
  end
  git[("git repository<br/>of a governed bank")]
  browser["web browser"]

  agent -- "streamable HTTP MCP" --> server
  agent -- stdio --> shim -- "HTTPS" --> server
  cli -- "REST" --> server
  cli -- "local pipe" --> daemon
  daemon --> wt
  daemon -- "heartbeats, uploads,<br/>reverse channel" --> server
  browser --> server
  server --> pg
  jobs --> pg
  ops --> pg
  worker --> pg
  server -- "commit, push" --> git
  jobs -- "pull" --> git
```

The server never sees a working tree: parsing and watching stay on your machine, and only the
extracted structure of committed trees is uploaded. Details: [How it works](docs/how-it-works.md).

______________________________________________________________________

## Quick start, step by step

You need Docker with Compose 2.24 or later on the server host, and a Windows x64 developer
machine.

### 1. Start the server

```sh
mkdir civyk-recall && cd civyk-recall
# Download docker-compose.yml and .env.example from deploy/ in this repository, then:
cp .env.example .env
# Edit .env: set RECALL_TAG to a release tag, and POSTGRES_PASSWORD and RECALL_KEY_PEPPER
# to two values from: openssl rand -hex 32
docker compose pull
docker compose up -d
curl http://127.0.0.1:7878/readyz
```

This starts `postgres`, `server`, `jobs` and `ops` from
`ghcr.io/civyk-official/civyk-recall-server`. Add `--profile worker` to also run
`ghcr.io/civyk-official/civyk-recall-worker`, which runs the optional model passes. The server
publishes `127.0.0.1:7878` only; put a TLS proxy in front of it to reach it from other machines
([Installation](docs/install.md#reach-the-server-from-other-machines)).

Issue the first admin key. It is printed once:

```sh
docker compose exec -T server civyk-recall-server keys create > admin.key
```

Open `http://127.0.0.1:7878/` and sign in with the tenant `default` and that key.

### 2. Install the Windows client

1. Download the Windows binaries (`civyk-recall.exe` and `civyk-recall-daemon.exe`) and
   `SHA256SUMS` from the [GitHub Releases](https://github.com/civyk-official/civyk-recall/releases)
   page, the same release as the server images.
2. Verify the checksums in PowerShell, in the download folder:

   ```powershell
   $sums = Get-Content .\SHA256SUMS
   foreach ($f in 'civyk-recall.exe', 'civyk-recall-daemon.exe') {
     $h = (Get-FileHash ".\$f" -Algorithm SHA256).Hash.ToLower()
     if ($sums | Where-Object { $_ -match "^$h\s+\*?(\S*/)?$([regex]::Escape($f))$" }) { "OK $f" }
     else { throw "SHA-256 mismatch: $f" }
   }
   ```

3. Put both files in one folder on your `PATH`, such as `%LOCALAPPDATA%\civyk-recall\bin`, and
   check: `civyk-recall --version`.

### 3. Sign the machine in and wire your agents

```powershell
civyk-recall agent login --server http://127.0.0.1:7878
# Open the printed /device link, sign in to the UI and approve the code.

cd C:\path\to\your\project
civyk-recall init --list                                   # the supported agents
civyk-recall init --agent claude --plan                    # prints the plan and its sha256
civyk-recall init --agent claude --apply --approved-hash <sha256>
```

`init` writes one MCP entry, `civyk-recall`, into each agent's configuration. By default it is the
stdio entry, which uses this machine's saved sign-in, so no key is written into any file. Restart
the agent, then ask it to call `brain_start` for its task.

**Your first notes.** With the machine signed in and no other setup, the agent's `brain_start` reads
the server's start packet, and `brain_note` stores a note that `brain_find` then finds. You create
no bank and need no git repository. On a fresh server the shared banks are kept in its database:
a note written from a repository folder goes to `project:<folder>`, created by that first note, and
a note written elsewhere goes to `global`. Every user of the tenant reads both, so a team on one
server shares them. Your preferences and profile stay in your private bank `user:<handle>`.

For Claude Code, Codex and Antigravity, `init` also wires hooks for
[cross-agent coordination](docs/coordination.md). They do nothing until coordination is turned on
in two steps (the server setting, then `civyk-recall coord enforce on` on the machine). Codex runs
them only after you approve them in Codex with `/hooks`, and Claude Code's new `.mcp.json` shows as
untracked in git.

The full walkthrough, with other machines, HTTPS and the code daemon, is in
[Installation](docs/install.md).

______________________________________________________________________

## Verify the images

Every image is signed by digest with Sigstore keyless signing; the signing identity is this
repository's publishing workflow. Verify an image with [cosign](https://docs.sigstore.dev/cosign/):

```sh
cosign verify ghcr.io/civyk-official/civyk-recall-server:<tag> \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/civyk-official/civyk-recall/.github/workflows/publish-images.yml@'
```

Use `civyk-recall-worker:<tag>` the same way for the worker image. The Windows binaries are
checked against `SHA256SUMS` from the same release (step 2 above).

______________________________________________________________________

## Documentation

| Document | What it covers |
| --- | --- |
| [How it works](docs/how-it-works.md) | The containers, banks and read sets, governed banks, retrieval, the code index, how agents connect |
| [Installation](docs/install.md) | Server, Windows client, sign-in, agent wiring, HTTPS for other machines, uninstall |
| [Cross-agent coordination](docs/coordination.md) | What coordination gives agents, the two steps to turn it on, wiring, limits and a walkthrough |
| [Commands](docs/commands.md) | `civyk-recall`, the memory verbs, `civyk-recall-server`, `civyk-recall-models`, `civyk-recall-daemon` |
| [MCP tools](docs/mcp-tools.md) | The `civyk-recall` MCP server, every tool and its parameters, protocol versions, limits |
| [Configuration](docs/configuration.md) | Every server setting and client setting |
| [Operations](docs/operations.md) | Monitoring, readiness causes, upgrade and rollback, maintenance, incident runbook |
| [Backup and restore](docs/backup-restore.md) | Scheduled and manual backups, restore, rebuilding governed banks from git |
| [Security model](docs/security.md) | Keys and roles, scoping, device login, what leaves your machine, container hardening |
| [Benchmarks](docs/benchmarks.md) | Method, datasets, hardware and dates of every published number |

______________________________________________________________________

## Video tutorials

A course of 22 short chapters teaches civyk-recall from the first sign-in to running the server.
Watch it in order as one playlist, or jump to the chapter you need.

**[The whole course as a playlist](https://www.youtube.com/playlist?list=PLUdiy-8EikPI)**

### Part 1: Using civyk-recall with your agents

| # | Chapter |
| --- | --- |
| 1 | [The app and the words it uses](https://www.youtube.com/watch?v=rAIl5hk4I7Q) |
| 2 | [Sign a machine in and wire your agents](https://www.youtube.com/watch?v=kDx0hcNzio0) |
| 3 | [First success: the start packet and a record](https://www.youtube.com/watch?v=ipQb999n2mg) |
| 4 | [Writing memory](https://www.youtube.com/watch?v=O6uHW0yFzuk) |
| 5 | [When the server is away: forwarding and the offline spool](https://www.youtube.com/watch?v=H2qnKkZwuEE) |
| 6 | [Loops: keeping unfinished work in view](https://www.youtube.com/watch?v=Jc7GzistwQo) |
| 7 | [Triage and decide: the Inbox and Review](https://www.youtube.com/watch?v=e8allVoGAkE) |
| 8 | [Banks and read sets](https://www.youtube.com/watch?v=y9IFNi63Dw4) |
| 9 | [Find and recall](https://www.youtube.com/watch?v=UhymV4FIrLI) |
| 10 | [Caring for memory quality: the Memory map](https://www.youtube.com/watch?v=_8frbiHu4-I) |
| 11 | [Your profile](https://www.youtube.com/watch?v=fe51jDjSKVc) |
| 12 | [Sharing and Session history](https://www.youtube.com/watch?v=N2sHFrs3bAA) |
| 13 | [Code intelligence: the daemon, the code tools and Code](https://www.youtube.com/watch?v=FO-xtVwzyBU) |
| 14 | [Keeping a brain checkout healthy](https://www.youtube.com/watch?v=hYr5iF2EaU8) |

### Part 2: Running the server

| # | Chapter |
| --- | --- |
| 15 | [Deploying the server](https://www.youtube.com/watch?v=8gy4nALFRkM) |
| 16 | [People and access: Users, Keys and Audit](https://www.youtube.com/watch?v=tGlHophxwQE) |
| 17 | [Providers and model roles](https://www.youtube.com/watch?v=m75FNNpUJUI) |
| 18 | [Analytics: spend, paid calls and evals](https://www.youtube.com/watch?v=0pzswPnfGCM) |
| 19 | [System: health and jobs](https://www.youtube.com/watch?v=fZxVo_BomAw) |
| 20 | [Mirrors and imports](https://www.youtube.com/watch?v=urBLjRuQs08) |
| 21 | [Backups, upgrades and incidents](https://www.youtube.com/watch?v=AhYd2KSj37k) |

### Part 3: Mastery

| # | Chapter |
| --- | --- |
| 22 | [Putting it together: one task end to end](https://www.youtube.com/watch?v=VSrMIxftHzY) |

______________________________________________________________________

## Benchmarks

civyk-recall's own measured results. Method, datasets, hardware and limits for each are in
[docs/benchmarks.md](docs/benchmarks.md).

### Long-term conversational memory: LongMemEval-S (2026-11-29)

100 held-out questions, stratified by question type; answers by Claude Sonnet 5.5 and judged by
Claude Haiku 5.5, both on the Anthropic API; two answer passes; CPU-only Windows host.

| Measure | Result |
| --- | --- |
| Accuracy, mean of two passes | **91.0%** (pass 1: 90, pass 2: 92) |
| Remote LLM calls when memory is written (100 histories) | **0** |
| Evidence-session recall@5 | **95.1** |
| Retrieval median, end to end | **42.7 ms** (indicative) |
| Context per question | 56.4k tokens on average (56,000-token selection budget) |

By question type, mean correct over the two passes:

| Question type | Questions | Correct (mean) |
| --- | --- | --- |
| single-session user | 14 | 14.0 |
| single-session assistant | 11 | 11.0 |
| single-session preference | 6 | 5.0 |
| multi-session | 27 | 23.5 |
| knowledge-update | 15 | 13.0 |
| temporal reasoning | 27 | 24.5 |

On all 500 LongMemEval-S questions, with a 33k-token context and Claude Haiku 5.5 as answerer and
judge, accuracy was 446 of 500 (89.2%) and 444 of 500 (88.8%) on the two judge passes, with
evidence-session recall@5 of 96.5% and recall@10 of 98.3%.

### Search and write latency

| Measure | Objective | Measured |
| --- | --- | --- |
| Server recall and search, one lookup (141 queries, 2026-11-07) | p50 150 ms, p95 500 ms | p50 68 ms, p95 438 ms |
| Search of a 15,000-record bank (test target) | under 50 ms | asserted by the server test suite |
| Governed write through git: request to answer (14 writes, 2026-11-27) | p50 2 s, p95 5 s | p50 4.31 s, p95 7.55 s: not met yet |
| A git write visible in server recall (n=5) | p95 60 s | p50 13.34 s, max 27.34 s |

### Retrieval quality

| Evaluation | Result |
| --- | --- |
| Memory retrieval, 28 held-out questions over 14,822 documents (2026-11-07) | Hit@1 25 of 28, Hit@5 27 of 28, MRR@10 0.918 |
| Code retrieval, 18 held-out questions over four repositories (2026-11-07) | MRR 0.963, hit@5 1.000 |
| Code retrieval, identifier queries | 279 of 279 at rank 1 |

### Recovery

| Drill (2026-11-08) | Target | Measured |
| --- | --- | --- |
| Rebuild governed banks from git into an empty database (63 banks, 15,946 records) | 30 min | 104.03 s |
| Restore the scheduled backup into an empty database | 30 min | 40.36 s |

______________________________________________________________________

## Security

- API keys are stored as HMAC hashes under a server-side pepper; a key is shown once when issued.
- Each machine gets its own key through a device login that a person approves; it can be revoked
  alone.
- Credential-shaped text is refused on every write; restricted records never reach an index, an
  embedding or a mirror row.
- The server publishes on loopback only by default, and PostgreSQL sits on an internal network
  with no route out.

See the [Security model](docs/security.md). To report a vulnerability, open an issue in this
repository asking for a private contact, without details of the vulnerability.

______________________________________________________________________

## Licence

Proprietary. Copyright Civyk. See [LICENSE](LICENSE).

- **Personal, non-commercial use is free.** You may use the published binaries and images for
  personal, non-commercial purposes at no cost.
- **Commercial use needs a commercial licence, priced per seat.** Any use by or for a business,
  including internal use, needs one. A seat is one person who uses civyk-recall, directly or
  through an AI agent acting for them.
- **Commercial licensing:** open an issue in
  [civyk-official/civyk-recall](https://github.com/civyk-official/civyk-recall/issues) titled
  "Commercial licence".
- No redistribution of modified binaries or images, no reverse engineering, no warranty.
