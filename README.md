# Civyk Recall

[![License: Proprietary](https://img.shields.io/badge/License-Proprietary-red.svg)](LICENSE)
[![MCP Compatible](https://img.shields.io/badge/MCP-Compatible-purple.svg)](https://modelcontextprotocol.io/)
[![Images: GHCR](https://img.shields.io/badge/images-ghcr.io-blue.svg)](https://github.com/orgs/civyk-official/packages?repo_name=civyk-recall)
[![Sigstore](https://img.shields.io/badge/Sigstore-signed-blue.svg)](https://sigstore.dev/)

**Start a task in one AI coding agent and resume it in another.**

Civyk Recall gives every AI coding agent one shared memory, skill library, and code index — so you stop repeating yourself across Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, and Windsurf.

Self-hosted on Docker Compose. Clients run on **Windows x64, macOS (arm64/x64), and Linux (x64/arm64, glibc 2.35+)**. Free for personal, non-commercial use; per-seat licence for commercial teams ([Licence](LICENSE)).

![Civyk Recall v0.7 showcase: 2-minute cross-OS install, stage-aware context, semantic code search, auto-wiki, Sleep undo, and live multi-agent coordination](docs/assets/recall-v07-showcase.gif)

*Watch the [75-second overview video](https://youtu.be/b5bZdWBY4Yg?list=PLUdiy-8EikPI) or browse the [12-chapter Video User Manual](#video-tutorials) (with YouTube auto-captions).*

[Quick start](#quick-start) · [What you can do](#what-you-can-do) · [Provider support](#provider-support) · [Video tutorials](#video-tutorials) · [Trust & privacy](#trust-privacy-and-numbers) · [Docs](#documentation) · [Licence](#licence)

---

## Quick start

Install the CLI, local code indexer, and `brain` alias with SHA-256 verification (optional `-VerifyCosign` / `--verify-cosign`), then launch guided onboarding:

```powershell
# Windows (PowerShell)
irm https://raw.githubusercontent.com/civyk-official/civyk-recall/main/install.ps1 | iex
```

```sh
# macOS / Linux (POSIX sh)
curl -fsSL https://raw.githubusercontent.com/civyk-official/civyk-recall/main/install.sh | sh
```

`civyk-recall onboard` walks you through the rest:
1. Starts a local Docker Compose server (or connects to your team server) with `solo`, `default`, or `power` sizing.
2. Signs this computer in and registers the background daemon to survive reboots.
3. Detects and wires your installed AI coding tools safely (reversible anytime).
4. Opens the **Getting started** checklist in your browser Inbox so you know everything is ready.

### Everyday commands

```sh
civyk-recall onboard         # Guided setup or repair (idempotent)
civyk-recall doctor --fix    # Diagnose and repair 6 health & boot checks
civyk-recall upgrade         # Atomic verified self-update with rollback
civyk-recall uninstall       # 3-tier safe removal (keeps data by default)
```

For manual Docker Compose, LAN HTTPS, or headless server installs, see [docs/install.md](docs/install.md) and [docs/operations.md](docs/operations.md).

---

## What you can do

- **Switch AI agents mid-task.** Save a compact handoff (`brain handoff`) in Claude Code with decisions, files changed, and failing tests. The next agent in Codex CLI or Antigravity picks up automatically with under 250 tokens — each tool keeps its own chat.
- **Start every task with the right context & rules.** `brain start` delivers only the rules, decisions, open loops, and exit checklist for your current stage (`plan`, `implement`, `verify`, `deploy`, `closeout`). After a long chat compacts, it restores rules cleanly without losing guardrails. Fresh installs include [starter global rules](docs/default-rules/README.md) out of the box.
- **Save decisions online or offline.** Capture learnings, bugs, and decisions once (`brain note` or the web UI). Secrets and prompt-injection patterns are blocked automatically. Offline? Notes wait safely in a local queue and sync when you reconnect (`agent spool drain | retry | archive`).
- **Find past decisions & keep personal preferences private.** Ask plain-English questions with hybrid `search` (semantic auto-embedding is on by default — zero external API keys needed). Keep personal habits in your private `user:<handle>` profile across every project.
- **Understand any codebase faster.** Ask *"Where do we retry failed payments?"* and find `scheduleNextAttempt` across 11 languages, even when names don't match. Check callers, blast radius, and impacted tests before editing — and read a repository wiki that stays updated automatically.
- **Run multiple AI agents together safely (on by default).** Parallel Claude Code, Codex CLI, and Antigravity sessions stay zero-leak when solo and share live status, fact-based peer challenge, messages, and file locks when active so edits don't collide. Watch it live in the real-time console Inbox and Sessions views.
- **Share team checklists & keep memory tidy automatically.** Write a `SKILL.md` checklist once and sync it across 5 tools (`brain skills sync`). Background Sleep merges duplicate notes and archives old closed loops with **30-day undo**.
- **Bring your own local or cloud models & cap spend.** Connect Ollama, LM Studio, Claude, Codex, Anthropic API, or Gemini with ordered fallback chains and hard daily spending limits — while CLI tool usage analytics stay strictly on your machine.

---

## Provider support

| Capability | Supported tools |
| --- | --- |
| **Session history replay** | Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, Windsurf |
| **Skill sync (`brain skills sync`)** | Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor |
| **Live messaging & edit coordination (on by default)** | Claude Code, Codex CLI, Antigravity |

`civyk-recall setup` configures installed clients automatically with rollback receipts; `civyk-recall init` supports 21+ clients.

---

## Video tutorials

Follow the **12-chapter Video User Manual** (`2560x1440`, YouTube auto-captions) — start with the [product overview](https://youtu.be/b5bZdWBY4Yg?list=PLUdiy-8EikPI) or open the [full playlist](https://www.youtube.com/playlist?list=PLUdiy-8EikPI).

<details open>
<summary><strong>All 12 chapters (Everyday Workflows · Team Operations · End-to-End)</strong></summary>

### Part 1: Everyday Developer Workflows (`U1`–`U8`)

| # | Code | Chapter | You'll learn how to |
| --- | --- | --- | --- |
| 1 | `U1` | [2-Minute Setup on Windows, macOS & Linux](https://youtu.be/hNvseTp1zlM?list=PLUdiy-8EikPI) | Install with one command, finish onboarding, and connect your agents |
| 2 | `U2` | [Start Every Task With the Right Context & Rules](https://youtu.be/qENj9NGxHHs?list=PLUdiy-8EikPI) | Load stage-aware briefings, checklists, and recover after compaction |
| 3 | `U3` | [Save Decisions, Learnings & Work Offline Safely](https://youtu.be/eY1A5zXsISs?list=PLUdiy-8EikPI) | Capture notes cleanly, block secrets, and sync offline queues |
| 4 | `U4` | [Track Open Work & Switch AI Providers Mid-Task](https://youtu.be/y7BeuDWZ9ew?list=PLUdiy-8EikPI) | Manage open loops, leave handoffs, and replay 6-provider sessions |
| 5 | `U5` | [Find Past Decisions, Preferences & Project Context Fast](https://youtu.be/StKlFzvnAoY?list=PLUdiy-8EikPI) | Search by meaning, inspect provenance, and manage private profile rules |
| 6 | `U6` | [Understand Any Codebase Faster](https://youtu.be/iR6xl8AEiCo?list=PLUdiy-8EikPI) | Use semantic code search, callers/impact, impacted tests, and repo wikis |
| 7 | `U7` | [Run Multiple AI Agents Together Safely](https://youtu.be/p_wnIQ6Jk50?list=PLUdiy-8EikPI) | Watch live sessions, message peers, and lock files across tools |
| 8 | `U8` | [Share Team Skills & Keep Memory Clean Automatically](https://youtu.be/z6n_UVxF_iM?list=PLUdiy-8EikPI) | Sync skills across 5 tools, triage Inbox, and run Sleep with 30-day undo |

### Part 2: Self-Hosting & Team Operations (`O1`–`O3`)

| # | Code | Chapter | You'll learn how to |
| --- | --- | --- | --- |
| 9 | `O1` | [Team Server Setup, Sizing & Access Control](https://youtu.be/Nw3MNf0vmsU?list=PLUdiy-8EikPI) | Pick sizing tiers, add teammates, scope API keys, and read audit logs |
| 10 | `O2` | [Connect Local & Cloud AI Providers & Control Spend](https://youtu.be/3Oz8XgqNTyg?list=PLUdiy-8EikPI) | Wire Ollama, LM Studio, Claude, Codex, Gemini, caps, and local usage |
| 11 | `O3` | [Keep Recall Healthy, Backed Up & Up to Date](https://youtu.be/ByFUSREZ6CQ?list=PLUdiy-8EikPI) | Run `doctor --fix`, monitor live jobs/mirrors, back up, upgrade, uninstall |

### Part 3: End-to-End Walkthrough (`W1`)

| # | Code | Chapter | You'll learn how to |
| --- | --- | --- | --- |
| 12 | `W1` | [Real-World Walkthrough: Start to Ship Across Two Agents](https://youtu.be/GbN-ltN6Oag?list=PLUdiy-8EikPI) | Complete one realistic bug fix end to end across two coding agents |

</details>

---

## Trust, privacy and numbers

- **Local-first & private:** Uncommitted code stays on your workstation. CLI usage analytics stay host-local over a 90-day rolling window. Bundled `all-MiniLM-L6-v2` ONNX embeddings run offline with zero external API calls.
- **Measured accuracy:** **91.0%** mean across 100 held-out LongMemEval-S questions with zero remote LLM calls at write time ([benchmark details](docs/benchmarks/2026-11-29-longmemeval.md)).
- **Compact agent footprint:** 14 MCP tools (13 core tools incl. `ask_wiki` plus conditional 14th `coord` on by default; set `RECALL_COORDINATION_ENABLED=false` for 13 core tools only).
- **Verified releases:** SHA-256 checksums + Sigstore Cosign signatures on client archives (`SHA256SUMS.sigstore.json`). Docker containers run non-root with read-only root filesystems.
- **Plain limits:**
  - Coordination is **on by default** (solo sessions stay zero-leak; disable server-wide with `RECALL_COORDINATION_ENABLED=false` or per machine with `civyk-recall coord enforce off`; Codex also needs `/hooks` trust; `RECALL_STAGE_GATE` stays opt-in `off` by default). Pre-edit hooks guard file-edit tools (`Edit`, `Write`, etc.), not arbitrary shell redirects (`>`, `sed -i`, `cp`); pushes/deploys/migrations use `civyk-recall rule-check ask`.
  - Direct MCP/CLI wiki generation works out of the box; automated background `wiki_refresh` synthesis requires the optional `--profile worker` container.
  - Set `RECALL_MEMORY_AUTO_EMBED=false` only if you want lexical-only memory search; set `RECALL_SEED_DEFAULT_RULES=false` to start with an empty `global` bank.

For full topology, security model, and sizing tables, see [docs/how-it-works.md](docs/how-it-works.md), [docs/architecture.md](docs/architecture.md), and [docs/operations.md](docs/operations.md).

---

## Documentation

| Guide | Covers |
| --- | --- |
| [docs/install.md](docs/install.md) | Cross-OS install, onboarding, LAN HTTPS, remote access, uninstall |
| [docs/how-it-works.md](docs/how-it-works.md) | Plain-language overview, containers, backups, FAQ |
| [docs/mcp-tools.md](docs/mcp-tools.md) | The 14 MCP tools (13 core incl. `ask_wiki` + `coord`) & CLI contracts |
| [docs/commands.md](docs/commands.md) | Full CLI reference (`civyk-recall`, `brain`, server, models, daemon) |
| [docs/coordination.md](docs/coordination.md) | Multi-agent messaging, peer challenge, file locks & hooks |
| [docs/operations.md](docs/operations.md) | Self-hosting, sizing tiers, backups, upgrades, incident runbook |
| [docs/default-rules/](docs/default-rules/README.md) | Starter global rules seeded on fresh installs |
| [docs/benchmarks/](docs/benchmarks/2026-11-29-longmemeval.md) | Retrieval evaluation setup, scores & limits |

---

## Licence

Civyk Recall is **proprietary software** (not open source). Personal, non-commercial use is free; commercial use requires a per-seat licence. See [LICENSE](LICENSE) for full terms, and open an issue for commercial licensing enquiries.
