# Installation

This page takes you from nothing to agents using civyk-recall across **Windows, macOS, and Linux**:
the 1-line installer and guided `civyk-recall onboard` wizard, sizing tiers, LAN HTTPS, manual
fallback, upgrades, and uninstall. Settings are in [Configuration](configuration.md); running the
server day to day is in [Operations](operations.md).

## Requirements

| Where | Needs |
| --- | --- |
| Server host | Docker with Compose 2.24 or later. See the recommended sizing tiers below; `mem_limit` values are non-reserved ceilings |
| Developer machine | One of the 5 supported client targets below; git; the coding agents you want to connect |

### Supported client platforms

| Platform | Release archive | Notes |
| --- | --- | --- |
| `windows-x64` | `civyk-recall-v<ver>-x86_64-pc-windows-gnu.zip` | Also publishes bare `civyk-recall.exe` / `civyk-recall-daemon.exe` |
| `macos-arm64` | `civyk-recall-v<ver>-aarch64-apple-darwin.tar.gz` | Apple Silicon; quarantine attribute cleared by `install.sh` |
| `macos-x64` | `civyk-recall-v<ver>-x86_64-apple-darwin.tar.gz` | Intel Macs; quarantine attribute cleared by `install.sh` |
| `linux-x64` | `civyk-recall-v<ver>-x86_64-unknown-linux-gnu.tar.gz` | Built on Ubuntu 22.04 (`glibc 2.35+`: Ubuntu 22.04+, Debian 12+, Fedora 36+, RHEL 10+) |
| `linux-arm64` | `civyk-recall-v<ver>-aarch64-unknown-linux-gnu.tar.gz` | Built on Ubuntu 22.04 (`glibc 2.35+`: Ubuntu 22.04+, Debian 12+, Fedora 36+, RHEL 10+) |

On **Windows with WSL2**, use the Linux binaries above inside WSL. If Docker Desktop already runs the server on Windows, connect WSL to it with `civyk-recall onboard --mode remote --server http://127.0.0.1:7878` (or run a standalone stack inside WSL with Docker Desktop WSL integration / Docker Engine).

### Recommended Docker sizing

`worker` is optional (`--profile worker`), and container `mem_limit` settings are ceilings rather than reserved RAM. Tune them in `.env` (`RECALL_*_MEMORY`, `RECALL_*_CPUS`, `RECALL_POSTGRES_*`; full guidance in [Operations](operations.md#recommended-docker-sizing)):

| Tier | Workload | `postgres` (`mem` / `cpu` / `shm`) | `server` (`mem` / `cpu`) | `jobs` (`mem` / `cpu`) | `worker` (optional) |
| --- | --- | --- | --- | --- | --- |
| **Solo minimal** | 1–5 repos | `1.5g–2g` / `1–2` / `512m` | `1g` / `1–2` | `1g–1.5g` / `1` | off |
| **Recommended default** | 5–20 repos | `2g` / `2` / `512m` | `2g` / `2` | `2g` / `1–2` | `2g–4g` / `2` |
| **Power / small team** | 20–50 repos | `4g–5g` / `2–4` / `1g` | `2g` / `2` | `2g` / `2` | `4g` / `2` |

## Quick install (recommended)

### 1. Run the 1-line installer

The installer detects your OS and CPU architecture (checking `glibc >= 2.35` on Linux and rejecting `musl`), downloads the matching archive and
`SHA256SUMS`, verifies SHA-256 checksums automatically, installs `civyk-recall`,
`civyk-recall-daemon`, and the `brain` alias, updates `PATH` (preserving `REG_EXPAND_SZ` and prepending on Windows; persisting for `fish`, `zsh`, `bash`, and POSIX `sh` on macOS/Linux), and launches `civyk-recall onboard` automatically in interactive terminals (including `curl ... | sh` via `/dev/tty` when stdout is a TTY; non-interactive runs print `civyk-recall onboard`).

**Windows (PowerShell):**

```powershell
irm https://raw.githubusercontent.com/civyk-official/civyk-recall/main/install.ps1 | iex
```

**macOS / Linux (POSIX sh):**

```sh
curl -fsSL https://raw.githubusercontent.com/civyk-official/civyk-recall/main/install.sh | sh
```

To verify `SHA256SUMS` cryptographically with [cosign](https://docs.sigstore.dev/cosign/) before
extracting, run the downloaded script with `-VerifyCosign` (Windows) or `--verify-cosign`
(macOS/Linux):

```powershell
# Windows
iex "& { $(irm https://raw.githubusercontent.com/civyk-official/civyk-recall/main/install.ps1) } -VerifyCosign"
```

```sh
# macOS / Linux
curl -fsSL https://raw.githubusercontent.com/civyk-official/civyk-recall/main/install.sh | sh -s -- --verify-cosign
```

Useful installer flags: `-Version <tag>` / `--version <tag>`, `-InstallDir <dir>` /
`--install-dir <dir>`, `-NoOnboard` / `--no-onboard`, `-NoAlias` / `--no-alias`, `-NoPath` /
`--no-path`.

### 2. Walk through `civyk-recall onboard`

`civyk-recall onboard` is idempotent — re-run it anytime to inspect, update, or repair your setup.

- **Local Docker server (`--mode local`):**
  1. Checks Docker first — offers to start Docker Desktop on Windows/macOS, prints the [Docker download link](https://docs.docker.com/get-docker/) if missing, and prints exact `docker` group guidance on Linux permission errors.
  2. Writes the canonical Compose stack into `~/.civyk/recall-server` (kept strictly separate from
     client data in `~/.civyk/memory` so purging client data never deletes server secrets or
     volumes). On re-runs, preserves tuned `.env` values and backs up modified Compose/Caddy files.
  3. On fresh interactive installs, prompts you to pick one of the 3 sizing tiers (`--tier solo|default|power`, recommending `default`), optional `--worker` profile, and optional `--lan-tls` (`--tls-host <host>`).
  4. Pulls images with live progress, starts the stack, waits for `/readyz`, and completes **automatic local enrollment** (Option A auth): mints the initial admin key inside the stack directory and enrolls this machine via RFC 8628 without manual copy-paste.
  5. Offers a **one-click Web UI sign-in** link (`/#ticket=<single-use-token>`) so your browser opens already signed in (never logged or printed in `--json`).
  6. Registers the cross-OS daemon user service with `--daemon-idle-ms 0` and checks reboot auto-start (`AutoStart` / `systemctl is-enabled docker` / `loginctl Linger`).
  7. Wires detected coding agents (Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, Windsurf) with rollback receipts and prints concise next steps. If no supported agent is installed yet, onboarding succeeds with an informational note.
- **Existing or remote server (`--mode remote --server https://recall.lan`):**
  1. Accepts bare hostnames (`recall.lan` normalizes to `https://recall.lan`; loopback defaults to `http://`). Re-running `onboard` defaults to your saved remote server and skips device login when saved credentials are still valid.
  2. When login is needed, prints a verification code and link (`/device?code=XXXX-YYYY` — also accepts `?user_code=`) and opens your browser automatically in interactive terminals.
  3. Registers the daemon service and wires your coding agents (skips local Docker boot checks in remote mode).

**Non-interactive examples:**

```sh
civyk-recall onboard --mode local --tier default --yes --non-interactive --json
civyk-recall onboard --mode remote --server https://recall.lan --non-interactive
```

When you first open the web UI, the **First-Run Checklist** on Inbox tracks checkout connection,
indexed repositories, shared banks, and optional provider/Sleep setup live over SSE.

## Manual fallback

Use the steps below if you prefer to deploy the server and client binaries manually instead of
using `install.ps1` / `install.sh` and `onboard`.

## 1. Start the server

1. Make a folder for the stack and put `docker-compose.yml` and `.env.example` from this
   repository's `deploy/` folder in it. For LAN HTTPS, also take `docker-compose.tls.yml` and
   `tls/Caddyfile`.
2. Create `.env`:

   ```sh
   cp .env.example .env
   openssl rand -hex 32    # once for POSTGRES_PASSWORD
   openssl rand -hex 32    # once for RECALL_KEY_PEPPER
   ```

   Set `RECALL_TAG` to a release tag from the
   [Releases](https://github.com/civyk-official/civyk-recall/releases) page, and the two secrets.
   `.env` holds secrets: keep it out of git, readable only by you.

   - `POSTGRES_PASSWORD` is part of the database URL, so use URL-safe characters (hex is safe).
   - `RECALL_KEY_PEPPER` must be at least 16 bytes. Changing it later invalidates every API key.
     To keep it in a file instead, set `RECALL_KEY_PEPPER_FILE`.
3. Optionally verify the images before you run them ([Verify the images](#verify-the-images)).
4. Start the stack:

   ```sh
   docker compose pull
   docker compose up -d
   curl http://127.0.0.1:7878/healthz     # {"status":"ok"}
   curl http://127.0.0.1:7878/readyz      # status "ready"
   ```

   The server starts once Postgres is healthy and applies the database migrations. `jobs`
   starts once the server is healthy and runs background work plus the ops schedule.
5. Local semantic ONNX embeddings (`all-MiniLM-L6-v2`, ~91 MB SHA-256 verified) are already pre-seeded
   offline inside the published Compose images (`RECALL_MODEL_DOWNLOAD=false`), so semantic code search
   and hybrid memory `search` (`RECALL_MEMORY_AUTO_EMBED=true` by default when bank embeddings exist)
   work out of the box. Set `RECALL_MEMORY_AUTO_EMBED=false` for lexical-only defaults (or
   `RECALL_MODEL_DOWNLOAD=true` on non-preseeded builds).
6. Issue the first admin key. It is printed once, alone on standard output:

   ```sh
   docker compose exec -T server civyk-recall-server keys create > admin.key
   ```

   Redirect only standard output (`>`, never `2>&1`); the key id goes to standard error. Keep
   `admin.key` in a password manager or a file only you can read. Lost keys cannot be shown
   again; issue a new one.
7. Open `http://127.0.0.1:7878/` and sign in with the tenant `default` and the admin key.

### Optional: the model worker

The `worker` profile runs the optional model passes (consolidation and standing-answer drafts,
wiki drafts, memory clusters) with the Claude Code, Codex and Gemini CLIs as sandboxed providers:

```sh
docker compose --profile worker up -d
```

The image bundles the Codex and Gemini CLIs. Claude Code is not redistributed in it: on the
worker's first start it is installed with npm (the pinned version) into the `cli-tools` volume,
once. That start needs to reach the npm registry (set `NPM_REGISTRY` for a mirror). If the install
fails, the worker still runs and Claude Code shows as down on the Providers screen until a restart
installs it.

Sign a provider in from the web UI's Providers screen. Paid API calls stay off until you turn the
paid switch on ([Configuration](configuration.md#paid-calls-and-caps)). Without this profile, those
jobs stay queued and everything else works.

## Verify the images

Each image is signed by digest with Sigstore keyless signing by this repository's publishing
workflow:

```sh
cosign verify ghcr.io/civyk-official/civyk-recall-server:<tag> \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/civyk-official/civyk-recall/.github/workflows/publish-images.yml@'
cosign verify ghcr.io/civyk-official/civyk-recall-worker:<tag> \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/civyk-official/civyk-recall/.github/workflows/publish-images.yml@'
```

To run exactly the image you verified, pin it by digest in `.env`:
`RECALL_IMAGE=ghcr.io/civyk-official/civyk-recall-server@sha256:<digest>` (and
`RECALL_WORKER_IMAGE` for the worker).

## 2. Install the client manually

The client is two executables: `civyk-recall`, the command line, and `civyk-recall-daemon`, the
local daemon that indexes your working trees. They must sit in the same folder.

1. Download the archive for your platform ([table above](#supported-client-platforms)),
   `SHA256SUMS`, and optionally `SHA256SUMS.sigstore.json` from the same release on the
   [Releases](https://github.com/civyk-official/civyk-recall/releases) page.
2. Verify checksums (and optionally Cosign):

   ```powershell
   # Windows (PowerShell)
   $archive = "civyk-recall-v<ver>-x86_64-pc-windows-gnu.zip"
   $h = (Get-FileHash ".\$archive" -Algorithm SHA256).Hash.ToLower()
   if (Get-Content .\SHA256SUMS | Where-Object { $_ -match "^$h\s+\*?$archive$" }) { "OK $archive" }
   else { throw "SHA-256 mismatch: $archive" }
   ```

   ```sh
   # macOS / Linux
   sha256sum -c SHA256SUMS --ignore-missing   # or: shasum -a 256 -c SHA256SUMS --ignore-missing
   cosign verify-blob SHA256SUMS \
     --bundle SHA256SUMS.sigstore.json \
     --certificate-oidc-issuer https://token.actions.githubusercontent.com \
     --certificate-identity-regexp '^https://github.com/civyk-official/civyk-recall/.github/workflows/publish-images.yml@'
   ```

3. Extract both binaries to a folder on `PATH` (for example `%LOCALAPPDATA%\civyk-recall\bin` on
   Windows or `~/.local/bin` on macOS/Linux). On macOS, clear Gatekeeper quarantine once:
   `xattr -d com.apple.quarantine ~/.local/bin/civyk-recall ~/.local/bin/civyk-recall-daemon`.
   Verify with `civyk-recall --version`.
4. Optional: the same executable answers as `brain` when symlinked/copied under that name.
   `civyk-recall install --alias` prints the plan for a `brain` command beside it.

## 3. Sign the machine in

```powershell
civyk-recall agent login --server http://127.0.0.1:7878
```

It prints a code and a link to `/device`. Open the link, sign in to the web UI, and approve the
code. The machine receives its own key, bound to you and this machine, which you can revoke alone.
`http://` is accepted only for a server on this machine; use `https://` for any other
([below](#reach-the-server-from-other-machines)).

Check the result:

```powershell
civyk-recall agent whoami --server-check
```

## 4. Wire your agents

From your project folder:

```powershell
civyk-recall setup                                          # discovers installed agents, wires unified MCP (--rollback supported)
civyk-recall init --list                                    # the supported agents and their files
civyk-recall init --agent claude --plan --diff              # what hooks/instructions it would write, and its sha256
civyk-recall init --agent claude --apply --approved-hash <sha256>
```

- `setup` and `init` configure the `civyk-recall` MCP entry. By default it runs the stdio shim
  (`brain mcp`), which uses this machine's saved sign-in so no key is written into any file, exposing
  the unified 13 core tools (incl. `ask_wiki`, plus conditional 14th `coord` when enabled).
- `--http` writes the server's HTTP endpoint (`<server>/mcp`) instead, with the key read from the
  `RECALL_API_KEY` environment variable, which the agent's environment must then hold.
- `--all` configures every supported agent; `--agent` is repeatable.
- `sessions` indexes session history across **6 providers** (Claude Code, Codex CLI, Antigravity,
  Gemini CLI, Cursor, Windsurf). `civyk-recall tools stats` (and web UI `/usage`) keeps CLI usage
  analytics strictly host-local over a 90-day rolling window.
- `brain skills sync` keeps `SKILL.md` skills synchronized across Claude Code, Codex CLI, Gemini CLI,
  Antigravity, and Cursor.
- For Claude Code, `init` wires session-history hooks — including debounced `Stop`/`SubagentStop`
  chunked turn upserts — into user-global `~/.claude/settings.json` to avoid duplicate firing across
  project folders (leave them out with `--no-session-history`).
- If the server is temporarily unreachable, queued writes wait in the offline spool; inspect or
  manage dead-lettered items with `civyk-recall agent spool archive|retry` (see [Commands](commands.md#civyk-recall-agent-spool-status--drain--archive--retry--pending-list--dead-list--dead-clear)).
- For Claude Code (`~/.claude/settings.json`), Codex and Antigravity, `init` also wires the hooks of
  [cross-agent coordination](coordination.md#wire-the-agents) (leave them out with
  `--no-coord-hooks`). Server coordination is on by default (`RECALL_COORDINATION_ENABLED=true`,
  exposing the conditional 14th `coord` MCP tool) and client hooks auto-run when signed in
  (`civyk-recall coord enforce off` opts out; `coord enforce on` adds fail-closed
  `rule-check`/`release-gate`). An explicit high-risk `PreToolUse` stage
  gate can also be enabled with `RECALL_STAGE_GATE=on`.
- **Codex runs new hooks only after you approve them.** Start Codex, type `/hooks` and trust the
  `civyk-recall hook coord` entries. `init` never writes that approval, and `civyk-recall coord
  enforce status` names the hooks still waiting.
- A new project file, such as Claude Code's `.mcp.json`, is untracked in git. Commit it to share the
  entry, or add it to `.git/info/exclude` or `.gitignore`; `init` edits neither.
- `civyk-recall init --rollback` restores the files of the last apply from their backups.

Then tell each agent how to use its memory. `civyk-recall install --provider claude` (or `codex`,
`gemini`, `antigravity`, `copilot`, `cursor`, `all`) writes a short pointer into the agent's
instructions file, again as a plan you approve by its hash.

Restart the agent and ask it to call `brain_start` with its task.

### Your first note

Nothing more is needed before the first note: no bank to create, no git repository, no local
checkout. With the machine signed in:

```powershell
cd C:\path\to\your\repository
civyk-recall note "First note: the server runs on port 7878 in Docker"
civyk-recall find "port"
```

or ask the agent to call `brain_note` and then `search`. On a fresh server the shared banks are
stored in its database:

| Where the note is written from | Bank |
| --- | --- |
| a repository folder | `project:<folder>`, created by the first note. The folder's name is the slug only when it already is one (lowercase letters, digits, `.`, `_`, `-`, at most 64 characters, not `global`); from any other folder pass `--project <slug>` |
| anywhere else | `global` |
| a preference or your profile | your private bank `user:<handle>` |

Every user of the tenant reads `global` and the project banks, so a team on one server shares them.
Loops and supersedes work in these banks too. An upgraded install keeps its git-backed banks; see
[Banks](how-it-works.md#tenants-banks-and-read-sets).

## 5. Index your code

The code tools start the daemon when none runs. To check it from a terminal:

```powershell
cd C:\path\to\your\repository
civyk-recall query status --action check
civyk-recall query explore --query "where is the configuration loaded"
civyk-recall agent status
```

The daemon indexes the repository, uploads the extracted structure of committed trees, and keeps
a reverse channel to the server open so that agents on any machine can ask code questions about
your checkout. The **Code** hub (`/code`) of the web UI lists the indexed repositories.

## Reach the server from other machines

The server publishes `127.0.0.1:7878` only. To let other machines in, put a TLS proxy in front of
it. The stack ships an opt-in Caddy proxy with its own internal CA, which needs no public domain:

1. Pick the host name clients will open, such as `recall.lan`, give the server host a fixed LAN
   address, and make the name resolve to it on every client (a router DNS entry or a hosts-file
   line).
2. Add to `.env`:

   ```sh
   COMPOSE_PATH_SEPARATOR=:
   COMPOSE_FILE=docker-compose.yml:docker-compose.tls.yml
   RECALL_TLS_HOST=recall.lan
   # Only for a port other than 443:
   # RECALL_TLS_PUBLISH=0.0.0.0:8443
   # RECALL_PUBLIC_URL=https://recall.lan:8443
   ```

   Setting `COMPOSE_PATH_SEPARATOR=:` keeps `COMPOSE_FILE` portable across Windows, macOS, and
   Linux (without it, Windows uses `;`). The shipped `tls/Caddyfile` blocks `/metrics` and host-local
   `@tool_usage` routes with `404` so neither is exposed over the LAN.

3. `docker compose up -d`. The server is then held to `127.0.0.1:7878` for the host's own agents,
   and Caddy is the one LAN listener.
4. Allow the HTTPS port through the host firewall, from the local subnet only. On Windows, in an
   elevated PowerShell:

   ```powershell
   New-NetFirewallRule -DisplayName "civyk-recall HTTPS (LAN)" -Direction Inbound -Action Allow `
     -Protocol TCP -LocalPort 443 -Profile Private -RemoteAddress LocalSubnet
   ```

5. Copy the CA's root certificate out (a public certificate, not a secret):
   `docker compose cp caddy:/data/caddy/pki/authorities/local/root.crt ./recall-lan-root.crt`.
6. On each client, trust the root once:
   - **Windows (current user):** `Import-Certificate -FilePath recall-lan-root.crt -CertStoreLocation Cert:\CurrentUser\Root`
   - **macOS:** `sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain recall-lan-root.crt`
   - **Debian / Ubuntu:** `sudo cp recall-lan-root.crt /usr/local/share/ca-certificates/ && sudo update-ca-certificates`
7. On each client, sign in with `civyk-recall agent login --server https://recall.lan` and wire
   its agents as in step 4.

Behind your own proxy instead, set `RECALL_PUBLIC_URL` to the URL people open, and
`RECALL_TRUSTED_PROXIES` to the address the proxy connects from, as the server sees it. Never list
an address untrusted clients can connect from. The proxy must overwrite `X-Forwarded-For`,
`X-Forwarded-Host` and `X-Forwarded-Proto` on every request. Do not expose `/metrics` beyond the
host: it needs no key.

## Upgrade

Update the client binaries atomically (verifies SHA-256 checksums, stops the daemon before
swapping, refreshes the owned `brain` alias and existing agent wiring, skips work cleanly when
already up to date, prints exact server upgrade steps if your local `RECALL_TAG` lags behind, and
rolls back automatically on failure):

```sh
civyk-recall upgrade --dry-run          # preview version and verify download
civyk-recall upgrade --verify-cosign    # also verify SHA256SUMS.sigstore.json
```

For server upgrades and database backups, see [Operations](operations.md#upgrade).

## Uninstall

`civyk-recall uninstall` runs safely in 3 tiers (always verifies target paths are real
directories, never symlinks or Windows junctions):

| Tier | Command | Removes | Preserves |
| --- | --- | --- | --- |
| **Tier 1 (default)** | `civyk-recall uninstall` | Daemon service, Recall agent wiring (strips only Recall-owned entries on drift; aborts before deleting binaries if rollback fails), agent logout, installed binaries, `PATH` entry | Client data (`~/.civyk/memory`), local Docker stack (`~/.civyk/recall-server`), Docker volumes |
| **Tier 2** | `civyk-recall uninstall --purge-data` | Tier 1 + client data directory | Local Docker stack and volumes |
| **Tier 3** | `civyk-recall uninstall --purge-server --yes` | Tier 1 + `docker compose down -v` and Recall-managed stack files only (preserves unrelated files in adopted directories) | Client data (add `--purge-data` to remove both) |

Preview any tier with `--dry-run` (add `--json` for machine-readable output). For a manual server
stack, take a final backup ([Backup and restore](backup-restore.md)), then run `docker compose
down` (`-v` deletes all volumes and data).
