# Installation

This page takes you from nothing to agents using civyk-recall: the server on a Docker host, the
Windows client on a developer machine, the machine's sign-in and the agent wiring. Settings are
in [Configuration](configuration.md); running the server day to day is in
[Operations](operations.md).

## Requirements

| Where | Needs |
| --- | --- |
| Server host | Docker with Compose 2.24 or later. See the recommended sizing tiers below; `mem_limit` values are non-reserved ceilings |
| Developer machine | Windows x64; git; the coding agents you want to connect |

### Recommended Docker sizing

`worker` is optional (`--profile worker`), and container `mem_limit` settings are ceilings rather than reserved RAM. Tune them in `.env` (`RECALL_*_MEMORY`, `RECALL_*_CPUS`, `RECALL_POSTGRES_*`; full guidance in [Operations](operations.md#recommended-docker-sizing)):

| Tier | Workload | `postgres` (`mem` / `cpu` / `shm`) | `server` (`mem` / `cpu`) | `jobs` (`mem` / `cpu`) | `worker` (optional) |
| --- | --- | --- | --- | --- | --- |
| **Solo minimal** | 1–5 repos | `1.5g–2g` / `1–2` / `512m` | `1g` / `1–2` | `1g–1.5g` / `1` | off |
| **Recommended default** | 5–20 repos | `2g` / `2` / `512m` | `2g` / `2` | `2g` / `1–2` | `2g–4g` / `2` |
| **Power / small team** | 20–50 repos | `4g–5g` / `2–4` / `1g` | `2g` / `2` | `2g` / `2` | `4g` / `2` |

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

## 2. Install the Windows client

The client is two files: `civyk-recall.exe`, the command line, and `civyk-recall-daemon.exe`, the
local daemon that indexes your working trees. They must sit in the same folder.

1. Download them and `SHA256SUMS` from the same release as your server images on the
   [Releases](https://github.com/civyk-official/civyk-recall/releases) page.
2. Verify them in PowerShell, in the download folder:

   ```powershell
   $sums = Get-Content .\SHA256SUMS
   foreach ($f in 'civyk-recall.exe', 'civyk-recall-daemon.exe') {
     $h = (Get-FileHash ".\$f" -Algorithm SHA256).Hash.ToLower()
     if ($sums | Where-Object { $_ -match "^$h\s+\*?(\S*/)?$([regex]::Escape($f))$" }) { "OK $f" }
     else { throw "SHA-256 mismatch: $f" }
   }
   ```

   In Git Bash, `sha256sum -c SHA256SUMS --ignore-missing` checks the files whose names match.
3. Move both files to a folder on your `PATH`, for example:

   ```powershell
   $bin = "$env:LOCALAPPDATA\civyk-recall\bin"
   New-Item -ItemType Directory -Force $bin | Out-Null
   Move-Item .\civyk-recall.exe, .\civyk-recall-daemon.exe $bin
   [Environment]::SetEnvironmentVariable('Path', "$([Environment]::GetEnvironmentVariable('Path','User'));$bin", 'User')
   ```

   Open a new terminal and check `civyk-recall --version`. It prints the version and the commit
   the binary was built from.
4. Optional: the same executable answers as `brain` when installed under that name.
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
  the unified 12-tool catalog (`<= 2,500` tokens across memory, continuity, and `code_*`).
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
  `--no-coord-hooks`). They do nothing until coordination is turned on: the server needs
  `RECALL_COORDINATION_ENABLED=true` (which also exposes the conditional 13th `coord` MCP tool),
  then each machine runs `civyk-recall coord enforce on`. An explicit high-risk `PreToolUse` stage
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
   COMPOSE_FILE=docker-compose.yml;docker-compose.tls.yml   # ':' instead of ';' on Linux and macOS
   RECALL_TLS_HOST=recall.lan
   # Only for a port other than 443:
   # RECALL_TLS_PUBLISH=0.0.0.0:8443
   # RECALL_PUBLIC_URL=https://recall.lan:8443
   ```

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
6. On each client, trust the root once, for example on Windows for the current user:
   `Import-Certificate -FilePath recall-lan-root.crt -CertStoreLocation Cert:\CurrentUser\Root`.
7. On each client, sign in with `civyk-recall agent login --server https://recall.lan` and wire
   its agents as in step 4.

Behind your own proxy instead, set `RECALL_PUBLIC_URL` to the URL people open, and
`RECALL_TRUSTED_PROXIES` to the address the proxy connects from, as the server sees it. Never list
an address untrusted clients can connect from. The proxy must overwrite `X-Forwarded-For`,
`X-Forwarded-Host` and `X-Forwarded-Proto` on every request. Do not expose `/metrics` beyond the
host: it needs no key.

## Uninstall

- On a developer machine: `civyk-recall init --rollback` in each wired project (and for home-scoped
  agents), `civyk-recall agent logout` (revokes the machine's key on the server and removes it
  locally), then delete the binaries and `%USERPROFILE%\.civyk\memory`.
- On the server host: take a final backup ([Backup and restore](backup-restore.md)), then
  `docker compose down`. `docker compose down -v` also deletes every volume, and with it all data.
