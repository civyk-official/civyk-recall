# Civyk Recall

[![License: Proprietary](https://img.shields.io/badge/License-Proprietary-red.svg)](LICENSE)
[![MCP Compatible](https://img.shields.io/badge/MCP-Compatible-purple.svg)](https://modelcontextprotocol.io/)
[![Images: GHCR](https://img.shields.io/badge/images-ghcr.io-blue.svg)](https://github.com/orgs/civyk-official/packages?repo_name=civyk-recall)
[![Sigstore](https://img.shields.io/badge/Sigstore-signed-blue.svg)](https://sigstore.dev/)

**Shared memory, local tree-sitter + ONNX code intelligence, 5-provider skill sync, and cross-vendor coordination for AI coding agents — on one server you run yourself.** Connect Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, Windsurf, and 21+ agents over a **12-tool unified MCP server (`<= 2,500` tokens)** so they remember decisions with Hot Handoffs, query your codebase without sending working-tree files off your machine, and stop colliding on shared files and branches.

[Why it exists](#the-problem) · [Capabilities](#what-runs-on-one-server) · [Quick start](#quick-start) · [Architecture](#architecture) · [Benchmarks](#benchmarks) · [Docs](#documentation) · [Tutorials](#video-tutorials) · [Licence](#licence)

[![Video: Watch 72s Overview](https://img.shields.io/badge/Video-72s_Overview_(1440p)-ff0000.svg)](https://youtu.be/0Z-z9DWzRdA?list=PLUdiy-8EikPI)

![civyk-recall v0.4 showcase: 12-tool unified MCP, database-first banks, local tree-sitter + ONNX code index, multi-provider skill sync, 5-hub Solo UI, and cross-vendor coordination](docs/assets/recall-v04-showcase.gif)

*Watch the [72-second `2560x1440` Hero Launch Video](https://youtu.be/0Z-z9DWzRdA?list=PLUdiy-8EikPI) or follow the [16-chapter v0.4 YouTube course](#video-tutorials) (with English captions).*

______________________________________________________________________

## The problem

Running AI coding agents across serious repositories hits four everyday walls:

1. **Every new session starts from zero.** Architectural decisions, resolved bugs, and unfinished loops disappear when a tab closes, so agents repeat solved work or re-introduce old bugs.
2. **Agents burn context re-grepping codebases.** Without a structural code map, each session reads files over and over just to trace symbols, callers, test targets, and change impact.
3. **Knowledge stays trapped inside one vendor.** Rules, `SKILL.md` skills, and session transcripts stay isolated when you switch between coding assistants.
4. **Parallel agents collide on the same repo.** Running Claude Code, Codex CLI, and Antigravity concurrently causes overwritten edits and conflicting branch pushes because vendor setups do not coordinate across provider lines.

**civyk-recall** fixes all four from one self-hosted Docker Compose server (`PostgreSQL 16` with `pgvector`) connected via `civyk-recall setup` (`--rollback` receipts) and `civyk-recall init` (21+ agents wired cleanly + snippets for 6 more; see [the command reference](docs/commands.md#civyk-recall-init)).

______________________________________________________________________

## What runs on one server

| Capability | What agents and teams get | Key architecture detail |
| --- | --- | --- |
| **Cross-vendor shared memory & continuity** | Shared database project (`project:<folder>`) and `global` banks, optional DB-first git-mirrored governed banks, open loops with owners/triggers, private `user:<handle>` profiles, `<250`-token **Hot Handoffs** (`brain handoff`), **6-provider session history** (Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, Windsurf), and opt-in **Autopilot Sleep consolidation** (`brain sleep`) with Inbox digests and 30-day Undo. | Zero-setup shared DB banks from the first `brain_note`; **91.0%** mean accuracy on 100 LongMemEval-S questions with **0 remote LLM calls on write** and credential/injection write guards. |
| **Local tree-sitter + ONNX code index** | Five focused MCP tools (`code_search`, `code_symbol`, `code_tests`, `code_context`, `code_status`, backed by 14 local code actions in `civyk-recall query`) parsing working trees locally across **11 programming languages** + JSON, YAML, TOML, XML, and Markdown ([table](docs/how-it-works.md#the-code-index)). | Dirty working trees **stay on your machine** (reverse WebSocket routing with committed-upload fallback). Compose images pre-seed SHA-256 `all-MiniLM-L6-v2` ONNX weights offline for semantic code search & similar symbols (`RECALL_MODEL_DOWNLOAD=false`). |
| **Cross-vendor coordination** | Live session presence across **Claude Code, Codex CLI, and Antigravity**; expiring leases with monotonic fencing tokens on files (`paths:`), branches, deploys, and migrations; pre-edit refusal hooks; peer messages printed under an untrusted-data warning; web UI Inbox conflict resolution & Health active leases ([guide](docs/coordination.md)). | **Off by default:** turn on with `RECALL_COORDINATION_ENABLED=true` on the server + `civyk-recall coord enforce on` per machine. |
| **Multi-provider skill sync & focused web UI** | `brain skills sync` keeps `SKILL.md` skills synchronized across **Claude Code, Codex CLI, Gemini CLI, Antigravity, and Cursor**; embedded React UI organized into **5 primary hubs** (`Inbox`, `Records`, `Sessions`, `Code`, `Usage`) + 15 Advanced routes in a collapsible drawer, with strictly host-local 90-day CLI analytics in `/usage`. | **Compact MCP budget:** `tools/list` exposes **12 unified tools (`<= 2,500` tokens)** (`brain_start`, `brain_note`, `brain_loop`, `search`, `show`, `sessions`, `profile`, and 5 `code_*` tools). |

Under the hood, the deployment has five parts: a **3-service core Docker server stack** (`postgres`, `server`, `jobs` running REST `/v1`, MCP `/mcp`, web UI `/`, `/metrics`, and daily backups, plus optional `--profile worker`), a **Windows x64 CLI & local daemon** (`civyk-recall` / `brain` and `civyk-recall-daemon`), a **12-tool unified MCP interface (`<= 2,500` tokens)**, a **5-hub + 15-Advanced React UI**, and **write-path injection/credential defence** that needs no LLM call and sends zero telemetry ([Security model](docs/security.md)).

> [!IMPORTANT]
> **Limits and requirements to know up front**
>
> - **Platform:** The server runs anywhere Docker with Compose 2.24+ does; the local CLI and code-index daemon run on **Windows x64 only**.
> - **Licence:** Proprietary — free for personal, non-commercial use; commercial use needs a per-seat licence ([Licence](#licence)). **Not open source.**
> - **Coordination opt-in & hook boundary:** Off by default (`RECALL_COORDINATION_ENABLED=true` + `civyk-recall coord enforce on`; Codex also requires trusting hooks with `/hooks`). Pre-edit hooks guard file-edit tools (`Edit`, `Write`, `MultiEdit`, `NotebookEdit`, `apply_patch`), **not shell commands** (`>`, `sed -i`, `cp`); branch pushes, deploys, and migrations are enforced by `civyk-recall rule-check ask`.
> - **Optional model worker & memory auto-embed:** Wiki synthesis, clustering, and provider-backed Sleep synthesis require `--profile worker` and a signed-in provider (paid calls disabled until opted in with caps). Published Compose images pre-seed `all-MiniLM-L6-v2` offline (`RECALL_MODEL_DOWNLOAD=false`), while `RECALL_MEMORY_AUTO_EMBED=false` keeps omitted-channel memory recall exact + lexical unless enabled.

______________________________________________________________________

## Quick start

You need Docker with Compose 2.24+ on the server host and a Windows x64 developer machine. Full walkthrough (LAN HTTPS, multi-machine setup, code daemon details): [Installation](docs/install.md).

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

This starts `postgres` (pinned by digest), `server`, and `jobs` (background queue + readiness probe, metrics snapshots, daily backups) from `ghcr.io/civyk-official/civyk-recall-server`. Add `--profile worker` to run `ghcr.io/civyk-official/civyk-recall-worker` for optional model passes. By default it binds `127.0.0.1:7878` only ([remote access setup](docs/install.md#reach-the-server-from-other-machines)).

Issue the first admin key (printed once), then open `http://127.0.0.1:7878/` and sign in with tenant `default`:

```sh
docker compose exec -T server civyk-recall-server keys create > admin.key
```

### 2. Install the Windows client

1. Download `civyk-recall.exe`, `civyk-recall-daemon.exe`, and `SHA256SUMS` from [GitHub Releases](https://github.com/civyk-official/civyk-recall/releases) matching your server release tag.
2. Verify checksums in PowerShell:

   ```powershell
   $sums = Get-Content .\SHA256SUMS
   foreach ($f in 'civyk-recall.exe', 'civyk-recall-daemon.exe') {
     $h = (Get-FileHash ".\$f" -Algorithm SHA256).Hash.ToLower()
     if ($sums | Where-Object { $_ -match "^$h\s+\*?(\S*/)?$([regex]::Escape($f))$" }) { "OK $f" }
     else { throw "SHA-256 mismatch: $f" }
   }
   ```

3. Put both executables in a folder on `PATH` (e.g. `%LOCALAPPDATA%\civyk-recall\bin`) and verify: `civyk-recall --version`.

### 3. Sign the machine in and wire your agents

```powershell
civyk-recall agent login --server http://127.0.0.1:7878
# Open the printed /device link, sign in to the web UI, and approve the code.

cd C:\path\to\your\project
civyk-recall setup                                         # discovers installed agents, configures MCP with --rollback receipts
civyk-recall init --agent claude --plan                    # prints hook/instruction plan and sha256
civyk-recall init --agent claude --apply --approved-hash <sha256>
```

`setup` configures the unified `civyk-recall` MCP entry (`brain mcp`, using your machine's saved sign-in so no API key is written into agent files) with `--rollback` support; `init` adds repository instructions and hooks. Restart your agent and ask it to call `brain_start`.

- **Zero-setup first notes:** Once signed in, notes written inside a repository folder auto-create a shared `project:<folder>` bank on the server (notes elsewhere go to `global`, preferences stay private in `user:<handle>`). No bank setup or git repository is required.
- **Turning on cross-agent coordination:** `init` also wires hooks for Claude Code, Codex CLI, and Antigravity (inactive until enabled). Set `RECALL_COORDINATION_ENABLED=true` on the server and run `civyk-recall coord enforce on` per machine (and run `/hooks` in Codex to approve). See [Cross-agent coordination](docs/coordination.md).

______________________________________________________________________

## Architecture

```mermaid
flowchart LR
  subgraph dev["Developer machine (Windows)"]
    agent["AI coding agent<br/>(Claude Code, Codex, Antigravity, Cursor, ...)"]
    shim["brain mcp<br/>(12-tool stdio shim)"]
    cli["civyk-recall CLI<br/>(also: brain)"]
    daemon["civyk-recall-daemon<br/>indexer and watchers"]
    wt[("working trees")]
  end
  subgraph host["Server host (Docker compose)"]
    server["server<br/>REST /v1, MCP /mcp, web UI, /metrics"]
    jobs["jobs<br/>embeddings, mirror pulls, retention, probe, daily backup"]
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
  worker --> pg
  server -- "commit, push" --> git
  jobs -- "pull" --> git
```

Working trees never leave your machine: parsing and watching run locally in `civyk-recall-daemon`, and only extracted structures of committed trees upload to the server. Details: [How it works](docs/how-it-works.md).

______________________________________________________________________

## Security and image verification

- **Keys & isolation:** API keys are stored as HMAC hashes under a server-side pepper and shown once. Each machine receives its own revocable key via interactive `/device` approval.
- **Safe writes:** Credential-shaped text is refused on every write; restricted records stay out of search indexes, embeddings, and mirrors; directive-like notes wait in review.
- **Hardened runtime:** Binds loopback by default; Postgres sits on an internal network with no outbound route; containers run non-root with a read-only root filesystem and no capabilities.
- **Image signing:** Verify every GHCR image by digest with [cosign](https://docs.sigstore.dev/cosign/):

```sh
cosign verify ghcr.io/civyk-official/civyk-recall-server:<tag> \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/civyk-official/civyk-recall/.github/workflows/publish-images.yml@'
```

Use `civyk-recall-worker:<tag>` the same way for the worker image. Details: [Security model](docs/security.md). To report a vulnerability, open an issue in this repository asking for a private contact without posting vulnerability details.

______________________________________________________________________

## Benchmarks

Headline measured results (methods, datasets, hardware, and caveats in [docs/benchmarks.md](docs/benchmarks.md)):

| Area | Headline result |
| --- | --- |
| **LongMemEval-S (100 held-out, 2 passes)** | **91.0%** mean accuracy (pass 1: 90, pass 2: 92; Claude Sonnet 5.5 answerer, Haiku 5.5 judge), **0 remote LLM calls on write**, **95.1** recall@5, **42.7 ms** median retrieval |
| **LongMemEval-S (all 500 questions)** | **89.2%** / **88.8%** across two passes (Haiku 5.5), **96.5%** recall@5, **98.3%** recall@10 |
| **Server search latency (141 queries)** | **p50 68 ms**, **p95 438 ms** (target: p50 150 ms, p95 500 ms) |
| **Code retrieval (4 repos, 18 questions + IDs)** | **MRR 0.963**, **Hit@5 1.000**, **279 / 279** identifier queries at rank 1 |
| **Disaster recovery drills** | **104.03 s** git rebuild (63 banks, 15,946 records); **40.36 s** scheduled backup restore (target: 30 min) |

<details>
<summary>Full LongMemEval-S, latency, retrieval &amp; recovery tables</summary>

### Long-term conversational memory: LongMemEval-S (2026-11-29)

100 held-out questions, stratified by question type; answers by Claude Sonnet 5.5 and judged by Claude Haiku 5.5, both on the Anthropic API; two answer passes; CPU-only Windows host.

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

On all 500 LongMemEval-S questions, with a 33k-token context and Claude Haiku 5.5 as answerer and judge, accuracy was 446 of 500 (89.2%) and 444 of 500 (88.8%) on the two judge passes, with evidence-session recall@5 of 96.5% and recall@10 of 98.3%.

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

</details>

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

Watch the [72-second `2560x1440` Hero Launch Video](https://youtu.be/0Z-z9DWzRdA?list=PLUdiy-8EikPI) plus a 16-chapter `2560x1440` course across Solo workflow (`S1`–`S10`), Operator & platform (`O1`–`O5`), and Capstone (`C1`), all public with English captions: **[Watch the full playlist on YouTube](https://www.youtube.com/playlist?list=PLUdiy-8EikPI)**.

<details>
<summary>All 16 chapters + 72s overview (playlist `PLUdiy-8EikPI`)</summary>

- **Overview (72s):** [Shared Memory, Rust AST Code Index & Cross-Provider Coordination](https://youtu.be/0Z-z9DWzRdA?list=PLUdiy-8EikPI)

### Part 1: Solo workflow (`S1`–`S10`)

| # | Code | Chapter |
| --- | --- | --- |
| 1 | `S1` | [The solo shell and signing in](https://youtu.be/a10-vYjMYv0?list=PLUdiy-8EikPI) |
| 2 | `S2` | [Wiring agents and the 12 Recall tools](https://youtu.be/WZEc57RpkfM?list=PLUdiy-8EikPI) |
| 3 | `S3` | [First success: `brain start` and a task packet](https://youtu.be/A5zmC7UjMdo?list=PLUdiy-8EikPI) |
| 4 | `S4` | [Writing memory, outcomes, and the offline spool](https://youtu.be/FXr49syP3gs?list=PLUdiy-8EikPI) |
| 5 | `S5` | [Loops, sleep, and agent handoff](https://youtu.be/r5GyGnUIAiE?list=PLUdiy-8EikPI) |
| 6 | `S6` | [Inbox triage and governed decisions](https://youtu.be/iTRi_HKK8-c?list=PLUdiy-8EikPI) |
| 7 | `S7` | [Banks, read sets, and hybrid search](https://youtu.be/4JPTEH-3gL4?list=PLUdiy-8EikPI) |
| 8 | `S8` | [Memory quality, profile, and session history](https://youtu.be/Ktt8FnV8kmw?list=PLUdiy-8EikPI) |
| 9 | `S9` | [Code intelligence: native index, daemon, and wiki](https://youtu.be/V8ruhDGA2mQ?list=PLUdiy-8EikPI) |
| 10 | `S10` | [Cross-provider agent coordination](https://youtu.be/zEqgSfKWoF4?list=PLUdiy-8EikPI) |

### Part 2: Operator & platform (`O1`–`O5`)

| # | Code | Chapter |
| --- | --- | --- |
| 11 | `O1` | [Deploying Recall and hardening cookie sessions](https://youtu.be/CKrRCLXCIOU?list=PLUdiy-8EikPI) |
| 12 | `O2` | [People, API keys, and audit logs](https://youtu.be/IiHsOeQDKdY?list=PLUdiy-8EikPI) |
| 13 | `O3` | [Providers, model roles, spend, and evals](https://youtu.be/OSR8xMMKZow?list=PLUdiy-8EikPI) |
| 14 | `O4` | [System health, background jobs, and mirrors](https://youtu.be/Z7E07Ef8aLs?list=PLUdiy-8EikPI) |
| 15 | `O5` | [Backups, upgrades, and incident recovery](https://youtu.be/hvXHZukUsd8?list=PLUdiy-8EikPI) |

### Part 3: Capstone (`C1`)

| # | Code | Chapter |
| --- | --- | --- |
| 16 | `C1` | [Putting it all together: solo to operator end to end](https://youtu.be/xen4JQLEMx0?list=PLUdiy-8EikPI) |

</details>

______________________________________________________________________

## Licence

Proprietary. Copyright Civyk. See [LICENSE](LICENSE).

- **Personal, non-commercial use is free.** You may use the published binaries and images for personal, non-commercial purposes at no cost.
- **Commercial use needs a commercial licence, priced per seat.** Any use by or for a business, including internal use, needs one. A seat is one person who uses civyk-recall, directly or through an AI agent acting for them.
- **Commercial licensing:** open an issue in [civyk-official/civyk-recall](https://github.com/civyk-official/civyk-recall/issues) titled "Commercial licence".
- No redistribution of modified binaries or images, no reverse engineering, no warranty.

______________________________________________________________________

## Feedback

Trying civyk-recall across Claude Code, Codex, Antigravity, or other MCP agents? Please open an [evaluation report](https://github.com/civyk-official/civyk-recall/issues/new?template=evaluation.md) or browse [issues](https://github.com/civyk-official/civyk-recall/issues) to share where setup stopped or how leases fit your workflow.
