# Configuration

Every civyk-recall program reads its configuration from environment variables. On the server they
come from `.env` next to `docker-compose.yml`; on a developer machine from your user environment.
An empty value counts as unset. A value outside its range stops the process at start with the
setting's name, never its value.

## Server settings

### Compose

These are read by `docker-compose.yml` itself.

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_TAG` | required | The release tag of the images to run |
| `POSTGRES_PASSWORD` | required | Password of the `recall` database role; part of the database URL, so use URL-safe characters |
| `RECALL_ENV_FILE` | `.env` | The env file every service reads |
| `RECALL_PUBLISH` | `127.0.0.1:7878` | Where the host publishes the server's port 7878 |
| `RECALL_DB_HOST` | `postgres` | `postgres`, or `paradedb` with the `paradedb` profile |
| `RECALL_IMAGE` | `ghcr.io/civyk-official/civyk-recall-server:<RECALL_TAG>` | Image of `server` and `jobs`; set it to pin a digest |
| `RECALL_WORKER_IMAGE` | `ghcr.io/civyk-official/civyk-recall-worker:<RECALL_TAG>` | Image of the opt-in `worker` |
| `RECALL_POSTGRES_IMAGE` | `pgvector/pgvector:pg16`, pinned by digest | Image of `postgres`. Change it only on purpose: see [Changing the PostgreSQL image](operations.md#changing-the-postgresql-image) |
| `RECALL_PARADEDB_IMAGE` | `paradedb/paradedb:0.19.5-pg16` | Image of the opt-in `paradedb` |
| `RECALL_PROVIDER_PROXY` | empty | Egress proxy for the provider CLIs, passed to them as `HTTPS_PROXY` |
| `RECALL_SERVER_MEMORY`, `RECALL_SERVER_CPUS` | `2g`, `2` | Limits of the server |
| `RECALL_POSTGRES_MEMORY`, `RECALL_POSTGRES_CPUS` | `2g`, `2` | Limits of Postgres (and ParadeDB) |
| `RECALL_POSTGRES_SHM_SIZE` | `512m` | Postgres `/dev/shm` size (avoids parallel-query shared memory errors) |
| `RECALL_POSTGRES_SHARED_BUFFERS` | `512MB` | Postgres `shared_buffers` (scale to ~25% of `RECALL_POSTGRES_MEMORY`) |
| `RECALL_POSTGRES_EFFECTIVE_CACHE_SIZE` | `1536MB` | Postgres `effective_cache_size` (scale to ~75% of `RECALL_POSTGRES_MEMORY`) |
| `RECALL_POSTGRES_WORK_MEM` | `16MB` | Postgres `work_mem` per sort/hash operation |
| `RECALL_POSTGRES_MAINTENANCE_WORK_MEM` | `64MB` | Postgres `maintenance_work_mem` for index builds and vacuum |
| `RECALL_JOBS_MEMORY`, `RECALL_JOBS_CPUS` | `2g`, `1` | Limits of `jobs` (including the ops schedule) |
| `RECALL_WORKER_MEMORY`, `RECALL_WORKER_CPUS` | `4g`, `2` | Limits of `worker` |
| `RECALL_TLS_HOST`, `RECALL_TLS_PUBLISH` | none, `0.0.0.0:443` | The LAN HTTPS proxy's host name and published address (`docker-compose.tls.yml`) |
| `RECALL_CADDY_IMAGE`, `RECALL_CADDY_MEMORY`, `RECALL_CADDY_CPUS` | `caddy:2.10.2-alpine`, `256m`, `1` | The proxy's image and limits |

### Server, keys and network

| Variable | Default | Values | Meaning |
| --- | --- | --- | --- |
| `RECALL_KEY_PEPPER` | unset | at least 16 bytes | API-key pepper (HMAC secret). A key issued under another pepper never validates |
| `RECALL_KEY_PEPPER_FILE` | unset | file path | File holding the pepper; wins over `RECALL_KEY_PEPPER` |
| `RECALL_ALLOWED_ORIGINS` | none | comma-separated origins | Browser origins allowed to call `/mcp` |
| `RECALL_TRUSTED_PROXIES` | none | addresses or networks | Reverse proxies whose `X-Forwarded-For` names the client. Never list an address untrusted clients connect from |
| `RECALL_LOOPBACK_HTTP_PEERS` | `none` (private bridge CIDRs in Docker server image) | comma-separated addresses or networks, or `none` | Container or NAT bridge peers whose unproxied plain-HTTP requests may use loopback browser session cookies when `Host` and `Origin` are strict loopback (`127.0.0.1`, `[::1]`, or `localhost`). Set `none` to require direct loopback peers. Reverse-proxy headers, non-loopback `Host` values, and `https://` `RECALL_PUBLIC_URL` configurations remain strictly enforced |
| `RECALL_PUBLIC_URL` | unset | `http(s)://` URL | The URL people open; the device login link is `<url>/device`. Set it behind any proxy |
| `RECALL_MIGRATE_ON_START` | `true` | `true`, `false` | Apply pending migrations at start |
| `RECALL_MIRROR_WEBHOOK_SECRET` (or `_FILE`) | unset | text | HMAC secret of the push webhook `POST /v1/tenants/{tenant}/mirror/webhook`; unset turns the webhook off |
| `RECALL_MODEL_DOWNLOAD` | `false` | `true`, `false` | Download the local `all-MiniLM-L6-v2` ONNX model if missing (`deploy/compose.yaml` images already pre-seed it offline) |
| `RECALL_MEMORY_AUTO_EMBED` | `true` | `true`, `false`, `1`, `0` | Auto-embed memory `search` queries on the server when `channels` is omitted so hybrid recall runs by default whenever bank embeddings exist (set `false` for explicitly lexical-only defaults; explicit `channels=["semantic"]` embeds whenever the model is present) |
| `RECALL_SEED_DEFAULT_RULES` | `true` | `true`, `false`, `1`, `0` | Seed [generic starter rules](default-rules/README.md) (`global/rules/core`, `conduct_md`, and 7 topic cards) when provisioning a fresh `database_first` tenant's `global` bank on first use. Set `false` to keep `global` empty; existing and governed brains are never touched |
| `RECALL_COORDINATION_ENABLED` | `true` | `true`, `false`, `1`, `0`, `on`, `off` | Cross-agent coordination: the `/coord` routes, conditional 14th `coord` MCP tool, SSE updates, and UI panels. On by default since `v0.7.6` (set `false` to disable). See [coordination](coordination.md#enabled-by-default-and-3-state-client-policy) for client `auto`/`on`/`off` behavior. Any other value stops the server at start |
| `RECALL_SESSION_HISTORY_SYNC` | unset (async) | `1`, `true`, `yes` | Run `session-history` hook transcript ingestion synchronously instead of offloading to a detached background worker |
| `RUST_LOG` | `info` | tracing filter | Log filter; logs go to standard error |

### Limits

| Variable | Default | Range | Meaning |
| --- | --- | --- | --- |
| `RECALL_MAX_IN_FLIGHT` | `256` | 1 to 65536 | Requests served at once; beyond it `503 overloaded` with `Retry-After: 1` |
| `RECALL_MAX_QUEUED_JOBS` | `10000` | 1 to 1000000 | Queued jobs per tenant and job kind |
| `RECALL_JOBS_KEEP_FINISHED` | `100000` | 1000 to 1000000 | Finished jobs each tenant keeps |
| `RECALL_REQUEST_TIMEOUT_SECS` | `30` | 1 to 3600 | A request still running after this answers `408 request_timeout` |
| `RECALL_BANK_EXPORT_TIMEOUT_SECS`, `RECALL_BANK_IMPORT_TIMEOUT_SECS` | 600 s | 1 to 86400 | Time limits of bank export and import |
| `RECALL_MAX_BANK_EXPORTS` | `4` | 1 to 16 | Bank exports streaming at once |
| `RECALL_MCP_MAX_SESSIONS` | `1024` | 1 to 100000 | Live MCP sessions in all |
| `RECALL_MCP_SESSIONS_PER_KEY` | `64` | 1 to 10000 | Live MCP sessions of one key |
| `RECALL_MCP_SESSION_IDLE_SECS` | `3600` | 60 to 604800 | An MCP session unused this long is dropped |
| `RECALL_MCP_INTERACTIVE_DEADLINE_MS` | `10000` | 100 to 60000 | How long a routed interactive tool waits for the agent before the server's fallback answers |
| `RECALL_MCP_LONG_DEADLINE_SECS` | `60` | 1 to 3600 | The same for slow tools |
| `RECALL_MCP_REQUEST_TIMEOUT_SECS` | 65 s | 2 to 7200 | Request timeout of `/mcp` and the routed tool routes |
| `RECALL_ROUTE_START_WAIT_SECS` | `60` | 0 to 600 | After a start, how long a routed call waits for an agent to reconnect |
| `RECALL_DEAD_LETTER_WINDOW_SECS` | `86400` | 60 to 7776000 | Dead-lettered jobs newer than this make readiness `degraded` |

### Governed banks (git mirrors)

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_MIRROR_SSH_KEY` | set by compose to the `mirror-credentials` volume | Private SSH key for mirror fetches and pushes |
| `RECALL_MIRROR_KNOWN_HOSTS` | set by compose | `known_hosts` holding the origin's host key, checked strictly; required with a key |
| `RECALL_MIRROR_SSH_PROGRAM` | `ssh` | The ssh program |
| `RECALL_MIRROR_PULL_SECS` | `60` | Period of the pull schedule; each period pulls the banks behind their remote, and every bank every 10 minutes. `0` leaves pulls to the webhook |
| `RECALL_MIRROR_CHANGE_DRIVEN` | `true` | A pull reads only the files its commits changed |
| `RECALL_MIRROR_MAX_LAG_SECS` | `300` | A governed bank whose last sync is older makes readiness `degraded` (`0`: off) |
| `RECALL_DRIFT_EVERY_SECS` | `86400` | Period of the drift check between git and the database rows |

### Code index

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_CODE_TREE_DELTA` | `true` | An upload stores only the entries that differ from the repository's newest base tree |
| `RECALL_CODE_REF_PRUNE` | `true` | Retention keeps the 8 newest committed trees, every checkout's head and every wiki's commit, and prunes the rest |

### Jobs and schedules

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_WORKERS` | `2` | Job claim loops |
| `RECALL_RETENTION_EVERY_SECS` | `3600` | Period of the retention job |
| `RECALL_EMBED_EVERY_SECS` | `600` | How often records without a vector are looked for |
| `RECALL_CLUSTERS_EVERY_SECS` | `21600` | Period of the memory clusters job (worker profile) |
| `RECALL_CONSOLIDATE_EVERY_SECS` | `86400` | *(Retired in `v0.7.6`)* Sleep Stages 2–4 now own consolidation; legacy `consolidate` cap entries emit a warning and queued rows drain as no-ops |
| `RECALL_STANDING_REFRESH_EVERY_SECS` | `86400` | Manual-only since `v0.7.6`; periodic scheduling is retired |
| `RECALL_WIKI_REFRESH_EVERY_SECS` | `3600` | How often uploaded wikis are queued for a refresh pass |
| `RECALL_LEARNED_FACTS_EVERY_SECS` | `0` (off) | Period of the job that turns failure-then-fix pairs in your sessions into learned fixes surfaced on **Learned facts** and `brain_start` |
| `RECALL_ARCHIVE_SWEEP_EVERY_SECS` | `86400` | Archive closed loops, lapsed facts and stale proposals in a write-through `global` bank |
| `RECALL_PROPOSAL_EXPIRY_EVERY_SECS` | `0` (off) | Archive proposals left unapplied for 14 days |
| `RECALL_PROFILE_EXPORT_EVERY_SECS` | `600` | Reconcile period of git-exported profiles |
| `RECALL_PROVIDER_HEALTH_EVERY_SECS` | `3600` | Provider health checks (never a model call) |
| `RECALL_JOB_CAP_SECS` | `3600` | Wall-clock cap of one job attempt |
| `RECALL_JOB_CAPS` | none | Per-kind caps, for example `embed=7200,retention=600` |

`0` turns a schedule off where the table says so.

### Ops schedule (in `jobs`: probe and backups)

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_PROBE_URL` | set by compose | The `/readyz` URL the availability probe reads |
| `RECALL_PROBE_SECS` | `60` | Probe period |
| `RECALL_PROBE_RETENTION_DAYS` | `35` | Days probe samples are kept |
| `RECALL_METRICS_URL` | set by compose | The `/metrics` URL the snapshots read |
| `RECALL_METRICS_SECS` | `300` | Snapshot period |
| `RECALL_METRICS_RETENTION_DAYS` | `14` | Days snapshots are kept |
| `RECALL_BACKUP_DIR` | set by compose | Directory of the scheduled dumps |
| `RECALL_BACKUP_EVERY_SECS` | `86400` | Backup period |
| `RECALL_BACKUP_KEEP` | `7` | Scheduled dumps kept (the newest always stays) |
| `RECALL_BACKUP_MAX_AGE_DAYS` | `30` | Older scheduled dumps are deleted |
| `RECALL_BACKUP_RUNS_RETENTION_DAYS` | `90` | Days finished backup runs are listed |
| `RECALL_PG_TIMEOUT_SECS` | `3600` | Budget of one `pg_dump` or `pg_restore` |

### Paid calls and caps

Every paid model call is behind one `paid` switch, off by default, per tenant with bank
overrides. Local providers are not paid. Every call is written to an append-only spend ledger.

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_PAID_CAP_PER_RUN` | `off` | Deployment default cap on paid calls per run, for every pass together |
| `RECALL_PAID_CAP_PER_DAY` | `off` | Deployment default cap on paid calls per tenant and UTC day |
| `RECALL_PROVIDER_SECRETS_DIR` | `/var/lib/civyk-recall/providers` | Provider secrets and CLI homes, in the worker only (write custody) |
| `RECALL_PROVIDER_SECRETS_READ_DIR` | none | Optional read-only provider-secret path on `server` (mounted `:ro` in Compose) so `brain_start` can run `kind = 'decision'` (`gemini-decision-2`) reranking in-process while keeping key writes sealed to `worker` |

A cap an admin stores for a tenant wins over these defaults. Turn the switch on and set caps with
`civyk-recall-models paid` and `caps`, or on the Spend screen. A cap is checked before every paid
call and refuses visibly.

### Fixed values

Every database connection has a statement limit of 30 s, a lock wait of 10 s and an idle
transaction limit of 60 s. Migrations run with their own budget (statement 1 h, lock wait 10 min).

## Client settings

Read by `civyk-recall` and `civyk-recall-daemon` on a developer machine.

| Variable | Default | Meaning |
| --- | --- | --- |
| `RECALL_DATA_DIR` | `%USERPROFILE%\.civyk\memory` | The data directory: saved sign-in, spool, local indexes, daemon state; must be absolute |
| `RECALL_SERVER_URL` | the saved sign-in | The server URL. `http://` is refused unless it names this machine |
| `RECALL_ALLOW_HTTP` | off | `1`, `on` or `true` allows `http://` to another machine; the key then crosses the network unencrypted |
| `RECALL_API_KEY` | the saved sign-in's key | Required with `RECALL_SERVER_URL` unless the saved sign-in holds a key for it. The HTTP entries `init --http` writes read it |
| `RECALL_TENANT` | the saved tenant, else `default` | |
| `CIVYK_USER` | none | The user calls act for |
| `RECALL_FORWARD` | on | `off` keeps every write local |
| `RECALL_FORWARD_TIMEOUT_SECS` | `60` | Seconds one forwarded write may take, 1 to 600 |
| `RECALL_HEARTBEAT_SECS` | `60` | Daemon heartbeat interval |
| `RECALL_UPLOAD` | on | `off` stops code index uploads |
| `RECALL_UPLOAD_WORKTREE` | off | `on` also offers working-tree content (the bank's code policy must allow it) |
| `RECALL_CHANNEL` | on | `off` uses plain heartbeats instead of the reverse channel |
| `RECALL_SESSION_HISTORY` | on | `off` turns the session-history writer off |
| `RECALL_SESSION_USAGE` | on | `off` stops the scan of Claude Code and Codex transcript folders for usage numbers (tokens, times, the repository; no session text) |
| `RECALL_COORD_HOOKS` | on | `off`, `0` or `false` turns the [coordination](coordination.md) hooks off silently |
| `RECALL_STAGE_GATE` | `off` | `on`/`1`/`true` enables the local `<1 ms` high-risk `PreToolUse` stage gate explicitly (zero HTTP calls; also enabled by `<data-dir>/stage-gate`); `off`/`0`/`false` disables it |
| `RECALL_DECISION_REMINDERS` | off | `1`, `on` or `true` enables opt-in turn-start decision ID reminders (also enabled by `<data-dir>/decision-reminders`; 250 ms timeout, max 3 allowlisted IDs marked untrusted) |
| `RECALL_INTERNAL_SUBPROCESS` | unset | Set to `1` on internal helper subprocesses to skip host-local CLI telemetry recording under `<data-dir>/mcp-calls/cli-<pid>.jsonl` |
| `RECALL_COORD_SESSION_TOKEN` | the stored token | The coordination session token for `coord` commands, when it is not in the file `coord heartbeat` stored |
| `RECALL_COORD_SESSION_ID` | none | The session id the coordination hooks and `rule-check` use when their input names none |
| `RECALL_COORD_FENCING_TOKEN` | none | The fencing token `rule-check ask` uses when `--fencing-token` is not given |
| `RECALL_COORD_DEPLOY_TARGET` | none | The deploy target slug for `rule-check ask deploy` |
| `RECALL_COORD_MODEL` | `unknown` | The model name a coordination session reports when neither the hook's input nor the transcript names one |
| `RECALL_COORD_OWNER_PID` | the agent's process | The process id a coordination session is bound to; the session ends when it exits |
| `RECALL_DAEMON_EXE` | `civyk-recall-daemon` next to `civyk-recall` | The daemon executable |
| `CIVYK_BRAIN` | none | A local checkout of a governed bank's repository, for the memory verbs |
| `CIVYK_BRAIN_CONFIG` | `%APPDATA%\civyk\brain.json` | The host configuration file (`root` and `settings`) |
| `CIVYK_BRAIN_START_PACKET_TOKENS` | `1500` | Token budget of `brain start` |
| `CIVYK_BRAIN_FIND_LIMIT` | `5` | Results of `brain find` |

`civyk-recall help --all` prints every client setting with its default, including the limits and
timeouts of the local writer (`CIVYK_BRAIN_*`).
