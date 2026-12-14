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
  availability measured by the `ops` probe over 30 days, the MCP success rate and the share of
  5xx answers over 7 days, and the backup state.
- The web UI's Health screen shows the same, and the Inbox strip shows each degraded cause.

The `ops` service probes `/readyz` every minute and keeps the samples for 35 days. A dead server
shows as `unreachable`; a stopped `ops` container shows as missing samples, not as downtime.

## Metrics

`GET /metrics` is Prometheus text and needs no key: scrape it on the host, never over the LAN (the
LAN HTTPS proxy answers 404 on it). Nothing in the stack keeps these series; point your own
Prometheus at the server and, for job counters, at the `jobs` and `ops` metrics listeners.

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

## Container hardening

- The server, `jobs`, `worker` and `ops` run as a non-root user (uid 10001) with a read-only root
  filesystem, a `tmpfs` at `/tmp`, no capabilities and `no-new-privileges`, under Docker's init.
- `pids_limit`, `mem_limit` and `cpus` bound every service.
- On stop, the server answers `/readyz` with `503 shutting_down` for 2 s while it still serves,
  then drains the requests in flight for at most 20 s. A worker gives running jobs 20 s and hands
  the rest back to the queue. The services have a 30 s `stop_grace_period`.

## Cross-agent coordination

[Coordination](coordination.md) lets live agent sessions see each other, take leases and message
each other. It is off by default and takes two steps.

| Where | Switch | Effect |
| --- | --- | --- |
| Server | `RECALL_COORDINATION_ENABLED=true` in `.env`, then `docker compose up -d` | The `/coord` routes, the `coord` tool and the Health and Inbox panels work. Off: `coordination_disabled` and no panels |
| Each machine | `civyk-recall coord enforce on` | That machine's agent hooks, `rule-check` and release scripts ask the server. Not on: they make no coordination request |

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
- **Fails closed.** A machine that has opted in refuses a push, deploy or migration check when the
  server cannot be asked (an outage, a timeout, a 5xx) or answers without a plain `enabled`. If the
  server is down and you must go on, run `civyk-recall coord enforce off` on that machine and
  `coord enforce on` again once the server is back.
- **A Codex hook that never fires** is usually one Codex has not been told to trust. Run
  `civyk-recall coord enforce status`; it names the hooks waiting for `/hooks` approval in Codex.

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
   `jobs`, `worker` and `ops` start after the server is healthy and never migrate.

   Migrations 0091 to 0093 add cross-agent coordination and run even while coordination is off. All
   three only add. 0091 (arriving in 0.2.0) takes a brief exclusive lock on the `api_keys` table,
   which every signed-in call reads, so apply it in a restart, after the backup of step 1. 0092
   rewrites and de-duplicates the Windows path keys of the coordination tables: let any active
   lease on a network (UNC) path expire or release it first. It touches nothing else. 0093 adds four
   columns to the coordination messages under a 5 s lock timeout; messages sent before it are marked
   `recipient_scope_captured = false`. Coming from 0.1.0, all three run; from 0.2.0, 0092 and 0093.
5. Read the server's start-up log for `NOTICE` lines from the migrations:
   `docker compose logs server`.
6. With the LAN HTTPS proxy on, recreate it so it reads its current Caddyfile:
   `docker compose up -d --no-deps --force-recreate caddy`.
7. Check that `/readyz` answers `ready` and the tenant status shows no new cause.
8. Install the Windows client of the same release on each developer machine.

## Downgrade or rollback

Migrations are forward-only. An older build refuses a schema with migrations it does not know; do
not get past that with `RECALL_MIGRATE_ON_START=false`. To roll back:

1. Stop the new version: `docker compose stop server jobs worker ops`.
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

## Maintenance

| When | Task |
| --- | --- |
| daily | Copy the newest scheduled dump off the host ([Backup and restore](backup-restore.md)) |
| weekly | Read `GET /v1/tenants/{t}/status`: no causes, availability coverage at or above 0.9, backups not stale |
| weekly | Review `keys list` and the Users screen: revoke keys of machines no longer in use, disable users who left |
| per release | Follow [Upgrade](#upgrade); restore a recent dump into a scratch stack to prove it works |
| yearly, or on a suspected leak | Rotate the governed banks' deploy key |

Retention runs by itself: the `retention` job (hourly by default) and the probe and backup
pruning. Session history is kept 180 days by default; an admin reads and sets it with
`GET` and `PUT /v1/tenants/{t}/sessions/retention` (`{"days": N}`).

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
| `backup_failing` | The latest scheduled backup failed | Read `docker compose logs ops`; usual causes: the `backups` volume is full, or `RECALL_PG_TIMEOUT_SECS` is too short |
| `backup_stale` | No scheduled backup succeeded within two periods | Check that `ops` runs and read its log |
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
| A write printed `state=spooled` | The server could not take it | `civyk-recall agent spool status`, then `agent spool drain` once the server is back |
