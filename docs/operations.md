# Operations

Running the civyk-recall server day to day: health, metrics, logs, upgrades and rollback,
maintenance, and what to do when something fails. In an API path, `{t}` is the tenant.

## Health

Liveness and readiness are separate:

- `GET /healthz` answers `{"status":"ok"}` while the process serves. The container healthcheck uses
  it, and the overload cap never refuses it.
- `GET /readyz` answers `503 not_ready` when the database does not answer. Otherwise it answers
  `200` with `status` `ready`, or `degraded` with `causes` (`code`, `count`, `detail`). It also
  reports the active lexical backend and the installed extensions. It needs no key, so it carries
  counts only, never tenant or bank names.
- `GET /v1/tenants/{t}/status` (with a key) gives the tenant's view: the readiness causes, the
  availability measured by the `jobs` probe over 30 days, the MCP success rate and the share of
  5xx answers over 7 days, and the backup state.
- The web UI's `Advanced -> Operate -> Health` screen shows the same, and the Inbox strip shows each degraded cause.

The `jobs` service runs an internal ops schedule that probes `/readyz` every minute and keeps the samples for 35 days. A dead server shows as `unreachable`; a stopped `jobs` container shows as missing samples, not as downtime.

## Metrics

`GET /metrics` is Prometheus text and needs no key: scrape it on the host, never over the LAN (the
LAN HTTPS proxy answers 404 on it). Nothing in the stack keeps these series; point your own
Prometheus at the server and, for job counters, at the `jobs` metrics listener.

| Metric | Meaning |
| --- | --- |
| `recall_http_requests_total`, `recall_http_request_duration_seconds` | Requests by method, route template and status; latency histogram |
| `recall_http_in_flight`, `recall_http_in_flight_limit`, `recall_http_shed_total` | Requests in flight, the cap, and requests shed with `503` |
| `recall_mcp_tool_calls_total`, `recall_tool_routes_total` | MCP tool calls by outcome; routed tool calls by answering side |
| `recall_agent_channels`, `recall_agent_channel_events_total` | Open agent channels; opens and closes |
| `recall_jobs`, `recall_jobs_queue_cap`, `recall_jobs_refused_total` | Queue depth by kind and state; the cap; refused enqueues |
| `recall_jobs_claimed_total`, `recall_jobs_finished_total`, `recall_jobs_failed_total`, `recall_job_duration_seconds` | Job counters of a process |
| `recall_mirror_last_sync_timestamp_seconds`, `recall_mirror_lag_seconds`, `recall_mirror_pull_failing`, `recall_mirror_push_failing` | Per governed bank |
| `recall_container_pids`, `recall_container_pids_limit` | Processes and threads against the container's `pids_limit` |

## Logs and correlation

Every process logs to standard error, filtered by `RUST_LOG` (default `info`): read them with
`docker compose logs <service>`. Every response carries `X-Request-Id`; a well-formed incoming id
is kept, so a proxy's id flows through. Problem bodies carry it as `request_id`, and job rows store
it. Quote the id when you trace a failed call.

## Recommended Docker sizing

`worker` is optional (`--profile worker`), and container `mem_limit` values are ceilings, not
reserved RAM. Configure overrides in `.env`:

| Tier | Workload | `postgres` (`mem` / `cpu` / `shm`) | `server` (`mem` / `cpu`) | `jobs` (`mem` / `cpu`) | `worker` (optional) |
| --- | --- | --- | --- | --- | --- |
| **Solo minimal** | 1–5 repos | `1.5g–2g` / `1–2` / `512m` | `1g` / `1–2` | `1g–1.5g` / `1` | off |
| **Recommended default** | 5–20 repos | `2g` / `2` / `512m` | `2g` / `2` | `2g` / `1–2` | `2g–4g` / `2` |
| **Power / small team** | 20–50 repos | `4g–5g` / `2–4` / `1g` | `2g` / `2` | `2g` / `2` | `4g` / `2` |

**Postgres tuning guidance.** Scale `RECALL_POSTGRES_SHARED_BUFFERS` to ~25% of
`RECALL_POSTGRES_MEMORY` and `RECALL_POSTGRES_EFFECTIVE_CACHE_SIZE` to ~75% (defaults: `512MB` and
`1536MB` for the 2 GB tier). Keep `RECALL_POSTGRES_SHM_SIZE` at `512m` (`1g` for the power tier) to
avoid parallel-query shared-memory errors. `RECALL_POSTGRES_WORK_MEM` defaults to `16MB` and
`RECALL_POSTGRES_MAINTENANCE_WORK_MEM` to `64MB`.

## Container hardening

- The `server`, `jobs` and `worker` containers run as a non-root user (uid 10001) with a read-only root
  filesystem, a `tmpfs` at `/tmp`, no capabilities and `no-new-privileges`, under Docker's init.
- `RECALL_PROVIDER_SECRETS_READ_DIR: ""` is explicitly cleared on `jobs` and `worker` so only
  `server` holds the read-only view for in-process decision-model reranking while `worker` alone
  holds write access (`RECALL_PROVIDER_SECRETS_DIR`).
- Over the opt-in LAN HTTPS proxy (`docker-compose.tls.yml`, using `COMPOSE_PATH_SEPARATOR=:` so
  `COMPOSE_FILE=docker-compose.yml:docker-compose.tls.yml` works on Windows, macOS, and Linux),
  `tls/Caddyfile` blocks both `/metrics` and host-local `@tool_usage` routes with `404` so
  telemetry stays loopback-only.
- `pids_limit`, `mem_limit` and `cpus` bound every service.
- On stop, the server answers `/readyz` with `503 shutting_down` for 2 s while it still serves,
  then drains the requests in flight for at most 20 s. A worker gives running jobs 20 s and hands
  the rest back to the queue. The services have a 30 s `stop_grace_period`.

## Client daemon service, reboot auto-start, and `doctor`

### Daemon user service (`agent daemon`)

Manage `civyk-recall-daemon` as a user-level background service on every supported OS:

```sh
civyk-recall agent daemon install|start|stop|restart|status|uninstall [--data-dir <dir>] [--json]
```

| OS | Manager | Unit / Task | Notes |
| --- | --- | --- | --- |
| Windows | Task Scheduler | `\civyk-recall-daemon` | Launched via `conhost.exe --headless`; removes legacy `civyk-recall-agent-daemon` on `install`. Note: `conhost.exe --headless` masks the exit code so `LastTaskResult` stays `0`; check liveness with `agent daemon status` or `civyk-recall doctor` |
| macOS | `launchd` | `dev.civyk.recall-daemon` | User LaunchAgent |
| Linux | `systemd --user` | `civyk-recall-daemon.service` | Graceful fallback when no user DBus session is active |

Every generated service manifest passes `--daemon-idle-ms 0` so the daemon stays resident through
slow Docker or server startups instead of self-exiting after 10 minutes of idle time.

### Boot and reboot auto-start verification

For unattended startup after a host reboot, verify each layer:

- **Docker engine:** confirm Docker Desktop `AutoStart` is enabled on Windows/macOS, or
  `systemctl is-enabled docker` reports `enabled` on Linux.
- **Compose services:** `postgres`, `server`, `jobs`, `worker`, and `caddy` all declare
  `restart: unless-stopped`.
- **Linux headless user service:** enable lingering (`loginctl enable-linger "$USER"`) and verify
  `loginctl show-user "$USER" -p Linger` reports `Linger=yes` so the `systemd --user` daemon unit
  starts at boot without an interactive login.

### Diagnostics (`civyk-recall doctor`)

```sh
civyk-recall doctor [--json] [--fix] [--data-dir <dir>] [--stack-dir <dir>] [--home <dir>]
```

Inspects 6 checks in one pass:

1. `version_match` — CLI and daemon version/commit match.
2. `server_auth` — saved credentials, `/readyz` (including degraded causes), and `whoami`.
3. `daemon_service` — service registration, liveness, `spool_dead`, and legacy duplicate tasks.
4. `boot_autostart` — Compose `restart: unless-stopped`, Docker Desktop `AutoStart` / Linux
   `systemctl is-enabled docker`, and `loginctl Linger`.
5. `harnesses_and_schemas` — wired AI harnesses and cached tool schemas.
6. `local_brain` — optional `CIVYK_BRAIN` check when set.

Pass `--fix` to register/restart the daemon service, remove any legacy duplicate Windows task, and
refresh stale harness wiring or cached tool schemas. Pass `--json` for structured output
(`status`, `checks[]`, `boot_autostart`, `fixes_applied[]`). Exits `0` on `ok`/`warn` and `1` on
`fail`.

## Cross-agent coordination

[Coordination](coordination.md) lets live agent sessions see each other, take leases and message
each other. Since **`v0.7.6`**, it is **on by default** on the server with 3-state client enforcement.

| Where | Switch | Effect |
| --- | --- | --- |
| Server | `RECALL_COORDINATION_ENABLED=true` (default; set `false` to disable) | The `/coord` routes, conditional 14th MCP `coord` tool, and Health/Inbox coordination panels work. Off: `coordination_disabled` and no panels |
| Each machine | `civyk-recall coord enforce auto\|on\|off` | Default `auto` runs agent hooks when signed in (`<250 ms` offline negative cache, solo zero-leak folding) with fail-closed gates dormant; `on` enables fail-closed `rule-check`/`release-gate`; `off` (`--all`) disables hooks and gates locally with zero network calls |

- **Check it.** `civyk-recall coord status` (or `GET /v1/tenants/{t}/coord/status`, which answers
  200 even when off) gives `enabled` and the counts of live sessions, leases, intents and open
  conflicts. The Health page shows the same in a **Coordination** panel, with each active lease,
  its fencing token and the time left. An admin can **Force release** a lease there.
- **Open conflicts** appear in the Inbox under **Needs a decision**; an admin awards the resource
  to one session or dismisses the conflict. Conflicts of ended sessions are dismissed for you.
- **On a developer machine,** `civyk-recall agent daemon` keeps each registered session's
  heartbeat, tied to the agent's own process. It does nothing, and makes no request, while
  coordination is off or no session is tracked. When it registers a session it logs one line:
  `coord session <id> registered: provider=<p> owner_pid=<pid|none> exe=<name|-> via=<ancestor|flag|env|fallback>`.
  `owner_pid=none` means no agent process was found and hook activity keeps the session alive.
- **Turn it off.** Set `RECALL_COORDINATION_ENABLED=false` and recreate the server: the routes go
  quiet and a machine that is opted in finds coordination off and carries on without it. To stop
  one machine, `civyk-recall coord enforce off`, or set `RECALL_COORD_HOOKS=off` for the hooks only.
- **Stage gate & rule dedupe.** `RECALL_STAGE_GATE=on` (or `<data-dir>/stage-gate`) enables the
  decoupled `<1 ms` local high-risk `PreToolUse` stage gate with zero HTTP calls (`off` by default
  since `v0.7.6`; no longer inherited from `coord enforce on`). `brain_start` tracks `bundle_sha256`
  per session (`bundle_unchanged: true` when unchanged) and triggers `resync=true` automatically
  after context compaction.
- **Sleep consolidation & legacy `consolidate` retirement (`v0.7.6`).** Sleep Stages 2–4 now own
  consolidation and LLM discovery using SQL keyset watermark draining, cross-program
  `session_commands` pairing + `T0` turn mining, episodic transcript `RuleSafetyGate` fixes, atomic
  multi-CLI call caps, and exclusive routing of `global/rules/*` candidates to `db_only`-acceptable
  `proposals` (zero silent mutations). The legacy `consolidate` job kind is retired (cap entries in
  `RECALL_JOB_CAPS` warn instead of failing, and queued rows drain as no-ops; `Role::Consolidate`
  remains and `standing_refresh` stays manual-only).
- **Fails closed.** A machine that has opted in refuses a push, deploy or migration check when the
  server cannot be asked (an outage, a timeout, a 5xx) or answers without a plain `enabled`. If the
  server is down and you must go on, run `civyk-recall coord enforce off` on that machine and
  `coord enforce on` again once the server is back.
- **A Codex hook that never fires** is usually one Codex has not been told to trust. Run
  `civyk-recall coord enforce status`; it names the hooks waiting for `/hooks` approval in Codex.

## Shared banks in the database

A fresh database needs no bank made by hand and no git repository before the first session. The
first start packet (`GET /v1/tenants/{tenant}/start`), destination
(`GET /v1/tenants/{tenant}/destination`, the bank a note without one goes to) or search without a
bank seeds a shared `global` stored in the database. Every unscoped write key of the tenant may
write it (its default role is `write`). An agent signed in with `civyk-recall agent login` and no
local brain then writes a note from a repository folder to `project:<slug>` (created by its first
note) and any other note to `global`; every user of the tenant reads both. Preferences and the
profile stay in each user's private `user:<handle>`. The database backups cover all of it
([Backup and restore](backup-restore.md)).

- To restrict the shared banks, an admin sets their default role: `PATCH
  /v1/tenants/{tenant}/banks/global` with `{"default_role": "read"}` (or `null` for no access
  without a grant). A grant on one key overrides the default for that key. A bank-scoped key never
  gets a default role.
- An install that already has a git-backed `global` or project bank, or any mirror binding, is not
  seeded and keeps its routing: notes need a project, as before.

### Provisioning mode

Whether a tenant is seeded is decided once and stored with it, never guessed from which rows exist:

| Mode | Set by | What it does |
| --- | --- | --- |
| `unset` | a new database (its `default` tenant), a tenant created later | nothing yet: the first start packet, destination or search without a bank makes it `database_first` |
| `governed` | the upgrade, for every tenant that already held a key, a bank other than a user bank, a mirror binding or a record; the database itself, when a git-backed `global`, project or legacy bank or a mirror binding is added to an `unset` tenant | shared banks are git repositories: nothing is seeded, no bank is created on first use, and a note or search without a bank answers `409 no_default_bank` |
| `database_first` | the first seeding of an `unset` tenant | the shared `global` is stored in the database, project banks are created on first use, and notes and searches without a bank are routed to a default |

A governed tenant stays governed when its bank or mirror rows are missing (a partial restore, a
mirror removed and added again): nothing is seeded while they are rebuilt. A database-first tenant
may still hold git-backed project banks added later.

Any key of the tenant reads the mode; an unscoped admin key changes it (audited as
`tenant.provisioning`):

```sh
curl -H "Authorization: Bearer $ADMIN_KEY" http://127.0.0.1:7878/v1/tenants/default/provisioning
curl -X PUT -H "Authorization: Bearer $ADMIN_KEY" -H 'content-type: application/json' \
  -d '{"mode": "governed"}' http://127.0.0.1:7878/v1/tenants/default/provisioning
```

- `governed` is always accepted: a fresh install that will use a git brain from the start can be
  set governed before its first session. Database-stored banks already made stay readable and
  writable by name; nothing defaults to them any more.
- `database_first` is accepted only while the tenant holds no git-backed `global`, project or
  legacy bank and no mirror binding (`409 provisioning_refused` otherwise); the next start packet
  then seeds `global`.
- `unset` cannot be set.

### Moving a database-stored bank to git

A shared bank stored in the database takes no git mirror: `civyk-recall-server mirror add` on it is
refused and changes nothing. Its records stay where they are, readable and writable. To keep a
project in git instead:

1. Create a git-backed bank under a new id, `POST /v1/tenants/{tenant}/banks` with
   `{"kind": "project", "name": "<new-slug>"}` (an admin key; git-backed is the default), then run
   `civyk-recall-server mirror add --bank project:<new-slug> ...`.
2. Name that project in new notes. Read what should move from the old bank's export
   (`GET /v1/tenants/{tenant}/banks/project:<old-slug>/export`) and write it again as notes, or
   keep reading the old bank, which stays searchable.

A tenant whose `global` is stored in the database stays database-first until an admin archives that
`global` and creates a git-backed one; notes without a project are then refused as on any governed
install.

### Deleting and restoring projects

Use the **Projects** screen (`/projects`) in the web UI or the admin-only REST routes to retire a
project cleanly with a 30-day recovery window:

- `GET /v1/tenants/{t}/projects` — list active and soft-deleted projects.
- `POST /v1/tenants/{t}/projects/{key}/soft-delete` — soft-delete a project (`project:<slug>` or
  `repo:<repo_id>`) with body `{"confirm": "<key or display_name>"}`. Active background jobs for
  the project are cancelled and the daemon tracks the tombstone via `DeletedRepoTracker`.
- `POST /v1/tenants/{t}/projects/{key}/restore` — restore a soft-deleted project within 30 days.

After 30 days (`deleted_projects.purge_after <= now()`), maintenance retention permanently purges
the project's records, banks, and repositories as `system:retention`. Protected bank kinds
(`global`, `legacy`, `user`, `scratch`, `harness`, `wiki`) and banks not in `cutover_state = 'steady'`
are refused. `audit_log` and `agent_session_usage` are always preserved.

## Upgrade

1. Take a backup with the running version and copy it off the host:
   `docker compose exec server civyk-recall-server backup --out /var/lib/civyk-recall/backups/before-<tag>.dump`.
2. Read the [CHANGELOG](../CHANGELOG.md) for the new release's upgrade notes.
3. Verify the new images ([Installation](install.md#verify-the-images)).
4. Set `RECALL_TAG` in `.env` to the new release, then:

   ```sh
   docker compose pull
   docker compose up -d                       # add --profile worker if you run it
   ```

   The new server applies the new migrations at start; one server migrates while others wait.
   `jobs` and `worker` start after the server is healthy and never migrate.

   Migrations 0091 to 0093 add cross-agent coordination and run even while coordination is off. All
   three only add. 0091 (arriving in 0.2.0) takes a brief exclusive lock on the `api_keys` table,
   which every signed-in call reads, so apply it in a restart, after the backup of step 1. 0092
   rewrites and de-duplicates the Windows path keys of the coordination tables: let any active
   lease on a network (UNC) path expire or release it first. It touches nothing else. 0093 adds four
   columns to the coordination messages under a 5 s lock timeout; messages sent before it are marked
   `recipient_scope_captured = false`. Coming from 0.1.0, all three run; from 0.2.0, 0092 and 0093.

   Migration 0094 (database-stored shared banks, [Provisioning mode](#provisioning-mode)) takes
   brief exclusive locks on the `banks` and `tenants` tables, which almost every call reads, each
   under a 5 s lock timeout, and installs triggers on `banks` and `mirror_state`. Restart the whole
   stack (`docker compose up -d`, so no old server holds those tables), after the backup of step 1.
   If the server's log reports a lock timeout for 0094, nothing of it was applied: start the server
   again. Every tenant that already holds data is marked `governed` and behaves as before.

   Migrations `0108` (`0108_coord_v2_identity_lifecycle.sql`, Coordination v2 identity/lifecycle),
   `0109–0111` (audit fixes, retention, and SSE/cache support), `0112` (worker claim tokens,
   durable vector dirty flags, and wiki draft retry scheduling), and `0115`
   (`0115_project_soft_delete.sql`, Projects 30-day soft-delete, restore, and automatic permanent
   purge) run automatically on startup and require no manual SQL steps. Take a backup before
   upgrading.
5. Read the server's start-up log for `NOTICE` lines from the migrations:
   `docker compose logs server`.
6. With the LAN HTTPS proxy on, recreate it so it reads its current Caddyfile (including the
   `@tool_usage` 404 block):
   `docker compose up -d --no-deps --force-recreate caddy`.
7. Check that `/readyz` answers `ready` and the tenant status shows no new cause.
8. Update each client with `civyk-recall upgrade` (or re-run `install.ps1` / `install.sh`), then
   run `civyk-recall doctor --fix` to refresh the daemon service and verify boot auto-start.

## Downgrade or rollback

Migrations are forward-only. An older build refuses a schema with migrations it does not know; do
not get past that with `RECALL_MIGRATE_ON_START=false`. To roll back:

1. Stop the new version: `docker compose stop server jobs worker`.
2. Set `RECALL_TAG` back to the previous release and `docker compose pull`.
3. Empty the database, then restore the backup from upgrade step 1:

   ```sh
   docker compose exec -T postgres psql -U recall -d postgres \
     -c "DROP DATABASE recall WITH (FORCE)" -c "CREATE DATABASE recall"
   docker compose run --rm server restore --in /var/lib/civyk-recall/backups/before-<tag>.dump
   ```

   Do not use `--clean` here: it drops only the dump's own objects, and a table a newer migration
   added can make the restore fail.
4. Start the stack and check `/readyz`.

Writes accepted between the upgrade and the rollback are lost for database-only data. That includes coordination sessions, leases and messages made after the upgrade; they are short-lived and agents register again on their next hook. Governed
banks lose nothing: git is canonical, and the restored mirror pulls the newer commits again.

For database-first shared banks (migration 0094), more data can live only in the database: a database-first tenant's
shared `global` and project banks, their kept history, and the notes, loops and supersedes users
wrote there. An older build without migration 0094 has no such banks, so a rollback by restore loses them. A governed
tenant (installed under `governed` mode) holds none unless an admin created a
database-stored bank by hand. Before such a rollback:

1. List what would be lost: `docker compose exec -T postgres psql -U recall -d recall -c "SELECT
   b.tenant_id, b.id, count(r.record_id) FROM banks b LEFT JOIN records r ON r.tenant_id =
   b.tenant_id AND r.bank_id = b.id WHERE b.kind IN ('global', 'project') AND b.storage_class =
   'db_only' GROUP BY 1, 2"`. No rows: nothing shared is lost.
2. Export each listed bank with the new build
   (`GET /v1/tenants/{tenant}/banks/{bank}/export`). Keep the files: they are the only copy once
   the database is restored.
3. After the rollback, the older build cannot hold a database-stored `global` or project bank. Put
   what matters back as notes in a git-backed bank, or upgrade again.

## Changing the PostgreSQL image

The `postgres` service's image is pinned by digest in `deploy/docker-compose.yml`, so
`docker compose pull` and a pull of the same tag by any other stack on the host never change it.
Change it only on purpose: a new image can bring a new operating system, and with it a new C
library whose text sort order differs from the one the database's indexes were built with.
PostgreSQL then logs `database "recall" has a collation version mismatch` on every connection, and
indexes on text columns can return wrong results until they are rebuilt.

1. Take a backup and copy it off the host.
2. Set `RECALL_POSTGRES_IMAGE` (or the digest in `deploy/docker-compose.yml`) to the new image and
   run `docker compose up -d`.
3. If the mismatch warning appears, rebuild every index that depends on a collation without
   blocking the service, one statement per call (`REINDEX ... CONCURRENTLY` refuses to run inside a
   transaction). List them with:

   ```sql
   select format('%I.%I', n.nspname, c.relname)
   from pg_index i
   join pg_class c on c.oid = i.indexrelid
   join pg_namespace n on n.oid = c.relnamespace
   where n.nspname not in ('pg_catalog', 'information_schema', 'pg_toast')
     and exists (select 1 from unnest(i.indcollation::oid[]) col where col <> 0)
   ```

   then run `reindex index concurrently <name>` for each (through `docker compose exec -T postgres
   psql -U recall -d recall`).
4. Check that no index is left invalid (`select count(*) from pg_index where not indisvalid` is 0),
   then record the new version: `alter database recall refresh collation version`.
5. Check that `/readyz` answers `ready` and the warning is gone.

## Maintenance

| When | Task |
| --- | --- |
| daily | Copy the newest scheduled dump off the host ([Backup and restore](backup-restore.md)) |
| weekly | Read `GET /v1/tenants/{t}/status`: no causes, availability coverage at or above 0.9, backups not stale |
| weekly | Review `keys list` and the Users screen: revoke keys of machines no longer in use, disable users who left |
| per release | Follow [Upgrade](#upgrade); restore a recent dump into a scratch stack to prove it works |
| yearly, or on a suspected leak | Rotate the governed banks' deploy key |

Retention runs by itself: the `retention` job (hourly by default) and the probe and backup
pruning, including pruning `>30d` `job:%` withdrawn `wiki_refresh` rows, full-loop vector GC, and
delta caching for `git_mirror_flush`. Session history is kept 180 days by default; an admin reads
and sets it with `GET` and `PUT /v1/tenants/{t}/sessions/retention` (`{"days": N}`).

## Incident runbook

Start with `GET /readyz` and `GET /v1/tenants/{t}/status`.

### Readiness causes

| Cause | Meaning | What to do |
| --- | --- | --- |
| `not_ready` (`503`) | The database does not answer | `docker compose ps postgres` and its log; check disk space; the server recovers by itself once Postgres answers |
| `mirror_pull_failing` | A governed bank's pulls keep failing (3 failed attempts, dead-lettered, or no successful sync for 15 minutes) | Read the job's `last_error` on the Jobs screen; fix the remote or the credentials; the next successful pull clears it |
| `mirror_push_failing` | The latest write-through push failed | Check the deploy key, its write access and `known_hosts`; agents spool writes meanwhile; the next pushed write clears it |
| `mirror_lagging` | A governed bank's last sync is older than `RECALL_MIRROR_MAX_LAG_SECS` | Check that `jobs` runs; `civyk-recall-server mirror pull --bank B` syncs now |
| `mirror_never_synced` | A mirror was added but never synced | `civyk-recall-server mirror pull --bank B`; start `jobs` if it is not running |
| `dead_lettered_jobs` | Jobs spent their attempts recently | Read their `last_error`; fix the cause, then `civyk-recall-server jobs requeue <id>` or Requeue on the Jobs screen |
| `mirror_drift` | The latest drift check found git and the rows differ, or found credential-shaped text | Read the report before trusting the mirror; fix the source, then `mirror rebuild` |
| `backup_failing` | The latest scheduled backup failed | Read `docker compose logs jobs`; usual causes: the `backups` volume is full, or `RECALL_PG_TIMEOUT_SECS` is too short |
| `backup_stale` | No scheduled backup succeeded within two periods | Check that `jobs` runs and read its log |
| `wiki_draft_failure` | A bank's latest `wiki_refresh` job within `dead_letter_window` ended with `partial_draft_failure` or `draft_error` | Inspect the job error and worker CLI budget/auth; rerun `wiki_refresh` after fixing |
| `provider_circuit_open` | An enabled provider has an open circuit (`degraded_retry`, `auth_required`, or `quota_cooldown`) | Check the Providers screen and sign-in/quota state; wait out cooldown or re-authenticate |
| `session_history_stale` | An active `coord_sessions` row older than 30 minutes has no `session_history` update for its user in the last 30 minutes | Confirm global `~/.claude/settings.json` hooks (incl. debounced `Stop`/`SubagentStop`) are wired and `civyk-recall agent status` is healthy |
| `status_unavailable` | The checks failed or took longer than 2 s | The database is slow or failing; look for `health.read_failed` in the server log |

### Other failures

| What you see | Meaning | What to do |
| --- | --- | --- |
| `503 overloaded` with `Retry-After: 1`; `recall_http_shed_total` rising | More than `RECALL_MAX_IN_FLIGHT` requests at once | Clients retry; if it persists, find the slow route before raising the cap or the server's limits |
| `503 queue_full`; `recall_jobs_refused_total` rising | A tenant has `RECALL_MAX_QUEUED_JOBS` jobs of one kind queued | Check that the process claiming that kind runs; raise `RECALL_WORKERS` if it is only slow |
| `503 push_failed` on a write | The write-through push failed; nothing was recorded | As `mirror_push_failing` |
| `503 host_offline` or `504 host_timeout` from `code_git` | No agent holding the repository is online | Start the daemon on a machine with the checkout (`civyk-recall agent status`) |
| Job error `could not start: Resource temporarily unavailable`, or git `cannot fork()` | The container is at its `pids_limit` | Compare `recall_container_pids` with its limit; a restart clears it |
| A job error names the wall-clock cap | An attempt ran past `RECALL_JOB_CAP_SECS` | Find why it is slow; raise that kind's cap only for legitimately long work |
| `paid_cap_reached` skips | A paid-call cap is reached | Raise or clear the cap if the spend is intended, otherwise leave it |
| Results marked degraded with paid off | A model pass took its fallback because paid calls are off | Expected while paid is off |
| A process exits at start naming a setting | A value is outside its range | Fix it ([Configuration](configuration.md)) |
| A new version fails at start with "previously applied but is missing" | The image is older than the schema | Run a version at least as new as the schema, or roll back by restore |
| A write printed `state=spooled` | The server could not take it | `civyk-recall agent spool status`, then `agent spool drain` once the server is back (`agent spool archive` or `agent spool retry` for dead ops) |
| `agent status` reports `spool_dead` or duplicate scheduled tasks | Dead-lettered local writes exist or more than one scheduled task points at the same agent job | Inspect with `civyk-recall agent spool dead list`, then `archive` or `retry`; remove the duplicate scheduled task |
