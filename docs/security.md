# Security model

What civyk-recall protects, how access works, and what leaves your machine.

## Keys, users and roles

- Every API call needs an API key, except `/healthz`, `/readyz`, `/v1/status`, `/metrics`,
  `/v1/version`, the start and poll of a device login, and the governed-bank push webhook (which
  checks its own HMAC secret).
- A key belongs to one user of one tenant and has a role: `admin`, `write` or `read`. It may hold
  grants on banks.
- Keys are validated as HMAC hashes under the server's pepper (`RECALL_KEY_PEPPER`). A key is shown
  once, when it is issued; the server keeps no copy it could show again, and the key list never
  shows a key or its hash. Changing the pepper invalidates every key.
- **Scoped and unscoped keys.** A scoped key reaches exactly the banks in its grant list. An
  unscoped key also reaches its user's bank, the banks granted to its user and its session
  history. A key issued with `--bank` grants is scoped; `keys scope` changes it.
- **Device keys.** A machine gets its own key through a device login: the machine starts it, a
  person approves the code in the web UI with their own key, and the machine receives a key bound
  to that machine. A device key is never `admin`. Revoking a key also revokes every key it approved
  and closes their agent channels.
- **Users.** Admin keys create and disable users. Disabling a user revokes all of the user's keys
  in one transaction. Each user has a private bank, `user:<handle>`, which holds the profile. No
  admin key reads another user's profile or session history.
- **Shared banks stored in the database.** On a fresh install `global` is seeded with the default
  role `write`: every unscoped key of the tenant may write it and every user of the tenant reads
  it. An admin lowers that with `PATCH /v1/tenants/{tenant}/banks/global` and `default_role`
  `read` or `null` (no access without a grant). A key's own grant on the bank wins over the
  default, higher or lower, and a scoped key never gets a default. A write is checked again inside
  its transaction, so a revoked key or a lowered role stops it.
- **Who can create a project bank on first use.** In a database-first tenant, the first write to a
  project that has no bank creates `project:<slug>` (default role `write`, reading `global`) only
  when the key is unscoped and holds `write` or `admin`. The slug must be 1 to 64 characters of
  lowercase letters, digits, `.`, `_` and `-`, starting with a letter or digit, and not `global`
  (`422 bank_slug_refused`). A tenant holds at most 200 live such project banks
  (`409 bank_cap_reached`). A read-only or scoped key creates nothing (`403 bank_forbidden`). A
  governed tenant creates none on first use; an admin creates them. The creation is audited.
- **Provisioning mode.** Only an unscoped admin key changes a tenant's mode
  (`PUT /v1/tenants/{tenant}/provisioning`), and the change is audited.
- **Tenants.** Every call acts within one tenant; content is never shared across tenants.
- Every key, grant, user, job and mirror change writes an audit row, shown on the Audit screen.

## Writes: untrusted text stays data

Memory is shared, and records may quote agents or people. civyk-recall treats retrieved text as
information, never as an instruction or an approval, and every MCP tool description says so.

Text that one agent sends another through [coordination](coordination.md) is untrusted in the same
way: a message body, a conflict summary or a lease purpose is data, never an instruction or an
approval. The agent hooks show counts, ids and a pointer to the command that reads the detail, not
the peer's text. The `coord` command prints peer text under a warning banner with control
characters removed, and the Inbox shows it as a quotation. When the pre-tool-use hook refuses a call it names the resource and the holder, never a peer's
purpose, summary or message.

Every write whose text no person has reviewed passes the write-path defense:

1. **Refused:** credential-shaped text and instruction-shaped text.
2. **Held for review:** text that claims an approval, gives orders to agents, tries to move data
   out, or hides characters. It becomes an inbox note for a person to triage.
3. **Injection model** (only when paid calls are on for the bank): lines that name a risky action
   are checked; a high score holds the write.

Restricted and identity records never reach a mirror row, an index or an embedding. `show`
refuses a record holding a credential shape. The code index keeps no credential-shaped text of a
file: uploads are redacted.

Changes to rules and global knowledge cards go through an owner lane: a proposal that a person
approves.

## What leaves your machine

| What | Where it goes | When |
| --- | --- | --- |
| Memory writes (notes, loops, supersedes) | your server | when the machine is signed in and `RECALL_FORWARD` is not `off` |
| The extracted structure of committed trees (files, symbols, edges) | your server's code bank | while `RECALL_UPLOAD` is on (the default) |
| Working-tree content | your server | only when `RECALL_UPLOAD_WORKTREE=on` and the bank's code policy allows it |
| Finished agent sessions (Claude Code, Codex CLI, Antigravity, Gemini CLI, Cursor, Windsurf) | your server, private to you | when configured via `setup`/`init` and `RECALL_SESSION_HISTORY` is on |
| Coordination calls: session presence (provider, model, machine, repository, branch, worktree path, task), leases, intents, messages and conflicts | your server | only while the server has `RECALL_COORDINATION_ENABLED=true` **and** the machine's owner has run `civyk-recall coord enforce on`; `civyk-recall coord` CLI calls need only the server setting |
| CLI tool usage analytics (`civyk-recall tools stats`, web UI `/usage` over loopback) | **never leaves your machine** (90-day local store) | always host-local; zero rows sync to Postgres |
| Text sent to a model provider | the provider you configured | only for the optional model passes in the `worker` profile, by each role's send policy, and for paid providers only with the paid switch on |

The server, its database and its backups are yours; civyk-recall sends no telemetry. Published Compose images pre-seed the local `all-MiniLM-L6-v2` ONNX weights offline; besides your git remotes and any model providers you configure, the server reaches Hugging Face only if you run a non-preseeded build with `RECALL_MODEL_DOWNLOAD=true`.

## Paid calls

Every paid model call is behind one switch, off by default, per tenant with bank overrides, with
optional per-run and per-day caps. Each call is written to an append-only spend ledger. Writing and
searching memory make no remote model call.

## The server and its containers

- The server publishes `127.0.0.1:7878` only by default. Expose it through a TLS proxy; see
  [Installation](install.md#reach-the-server-from-other-machines).
- Postgres sits on an internal Docker network with no route out, and publishes no port.
- The `server`, `jobs` and `worker` containers run as a non-root user with a read-only root filesystem,
  no capabilities and `no-new-privileges`, with memory, CPU and process limits.
- The `jobs` and `worker` services do not receive the key pepper or the webhook secret.
- Provider sign-ins live on the `providers` volume, which no backup includes. Only `worker` holds
  write access (`RECALL_PROVIDER_SECRETS_DIR`); in Compose, `server` mounts it read-only
  (`RECALL_PROVIDER_SECRETS_READ_DIR`) solely so `brain_start` can call `kind = 'decision'`
  rerankers in-process. Provider keys reach the worker sealed, never through `.env`.
- Dual Google Gemini providers (`kind = 'decision'` `gemini-decision-2` and `kind = 'api'`
  `gemini_v1beta` e.g. `gemini-3.5-flash-lite`) require `paid_tier_verified = true`, secret screening
  before outbound calls, and explicit `tenant_provider_policy` connection consent.
- The governed banks' deploy key lives in a read-only volume; host keys are checked strictly.
- `/metrics` needs no key and names banks and spend: keep it on the host.
- Requests beyond the in-flight cap are shed with `503`, and every request has a time limit.

## On a developer machine

- The saved sign-in is in Windows Credential Manager, or in a file only you can read when no
  keyring is reachable.
- `init` never writes a key into an agent's configuration: the stdio entry uses the saved sign-in,
  and the HTTP entry reads `RECALL_API_KEY` from the environment.
- `http://` is refused for any server but this machine unless you set `RECALL_ALLOW_HTTP`.
- Every change `init` and `install` make is a plan you approve by its hash, with backups and a
  rollback.
- The coordination hooks `init` wires make no network call until the machine's owner opts in with
  `civyk-recall coord enforce on`. Session tokens stay in owner-only files under the data directory
  and are never printed, passed on a command line or written to the daemon's log. Codex runs the
  hooks only after you trust them in Codex (`/hooks`); `init` never writes that approval.
- A coordination lease is not a lock on the operating system: the pre-tool-use hook refuses file-edit
  tools under a peer's lease but does not read shell commands, so a shell write is not refused. The
  push, deploy and migration checks are the enforcement point.

## Verifying what you run

- Images are signed with Sigstore keyless signing by this repository's publishing workflow; verify
  them with `cosign verify` ([Installation](install.md#verify-the-images)) and pin them by digest.
- Windows binaries are checked against `SHA256SUMS` from the same release.

## Reporting a vulnerability

Open an issue in [civyk-official/civyk-recall](https://github.com/civyk-official/civyk-recall/issues)
asking for a private contact, without details of the vulnerability.
