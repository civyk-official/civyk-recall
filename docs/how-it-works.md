# How civyk-recall works

A tour of what runs where, where the data lives, how memory is searched and how agents reach the
server. Each section links to the page with the full detail.

## The containers

civyk-recall runs as several containers from one `docker compose` stack (project name
`civyk-recall`). The `server`, `jobs` and `ops` services run the same program,
`civyk-recall-server`, each in a different mode.

| Container | Starts | What it does | What it holds |
| --- | --- | --- | --- |
| `postgres` | always | the database (PostgreSQL 16 with pgvector) | the `pgdata` volume: every row |
| `server` | always | answers every request: REST, MCP, the web UI, `/metrics`; migrates the schema at start | the `data` volume (mirror clones, embedding model), the `backups` volume, the governed banks' deploy key (read-only) |
| `jobs` | always | background work: embeddings, pulls of governed banks from git, the daily drift check, retention | shares `data` and the deploy key with the server |
| `ops` | always | the availability probe every minute, metrics snapshots and the daily database dump | the `backups` volume (the last 7 dumps by default) |
| `worker` | opt-in (profile `worker`) | the model passes that run the subscription CLIs (Claude Code, Codex, Gemini CLI) | the `providers` volume: those CLIs' sign-ins, which nothing else mounts |
| `paradedb` | opt-in (profile `paradedb`) | an alternative Postgres with BM25 search (`pg_search`, AGPL-3.0) | its own volume |
| `caddy` | opt-in (`docker-compose.tls.yml`) | HTTPS for your LAN in front of the server | its CA root and key |

Postgres sits on an internal network with no route out. By default the server publishes only
`127.0.0.1:7878`, so nothing outside the host reaches it until you add a TLS proxy
([Installation](install.md#reach-the-server-from-other-machines)).

## Tenants, banks and read sets

A **tenant** is one isolated space; a fresh database has the tenant `default`. Inside a tenant,
memory lives in **banks**. A bank is the unit of isolation, policy and lifecycle.

| Kind | Bank id | Storage | Who writes |
| --- | --- | --- | --- |
| global | `global` | database (a fresh install) or git-backed | through review lanes |
| project | `project:<slug>` | database (a fresh install) or git-backed | through review lanes |
| user | `user:<handle>` | database (default) or git-backed | its user |
| harness | `harness:<name>` | database, with retention | a write key |
| scratch | `scratch:<name>` | database, expires by itself | a write key |
| code | `code:<repo-id>` | database, rebuildable | the indexer only (agent uploads) |
| legacy | `legacy` | git-backed | read-only |

- **Shared banks, in the database or in git.** On a fresh install `global` is stored in the
  database, and a project bank is created by the first note written to it, so nothing has to be
  set up and no git repository is needed. Every user of the tenant reads them, and every write goes
  through the same checks, receipts and revision history as a git-backed bank. A tenant's
  **provisioning mode** decides which: `database_first` (a fresh install), or `governed`, where
  shared banks are git repositories and none is ever created for you. An install upgraded from an
  earlier release is marked `governed` and behaves as before. An admin reads or changes the mode
  ([Operations](operations.md#provisioning-mode)).
- **Moving a database-stored bank to git is not direct.** `mirror add` refuses such a bank. Create a
  git-backed project bank under a new name, mirror that one, and write new notes there
  ([Operations](operations.md#moving-a-database-stored-bank-to-git)).
- **Read set.** Each bank has an ordered list of banks it recalls through. One query searches the
  bank and its read set, and every score is multiplied by a decay per step of distance. A new
  project bank reads `global` by default. Read sets never widen what a key may read.
- **Widening.** A search of a project bank widens to the other project banks the key may read
  when its best lexical score is under a floor or the question names another project.
- **Writes never cross banks.** Moving knowledge from one bank to another files a proposal in the
  target bank's lane.
- **Lifecycle.** Archive makes a bank read-only and hides it from search. Forget is a hard delete,
  only for database banks. Export is signed JSONL; import works only into database banks.
- **Restricted records** never reach a mirror row, an index or an embedding.

## Where the data lives

There are two kinds of data, and they are protected differently.

**Governed banks: git is the source of truth.** A governed bank (a git-backed `global` or `project:<slug>`, and a
user bank you choose to back with git) is bound to a branch of a git repository with
`civyk-recall-server mirror add`. When an agent writes a note, a loop or a supersede, the server
commits it in its own clone, runs the commit checks, pushes it, and only then updates the database
rows (write-through). The `jobs` container pulls each governed bank on a schedule, so edits made
elsewhere show up too. If the database is lost, these banks come back from git with
`civyk-recall-server mirror rebuild --bank <bank>`.

**Database-only data: backups protect it.** User banks and profiles, a fresh install's shared `global` and project banks, session history, scratch and
harness banks, code indexes, the spend ledger, the audit log and jobs live only in Postgres. The
`ops` container dumps the whole database every day and keeps the last 7. Copy the dumps off the
host: see [Backup and restore](backup-restore.md).

## How memory is searched

Records are ranked in two places:

- **On your machine**, the `find` verb searches a local index of a governed bank's git checkout:
  BM25 with an exact match for a bare id, alias or path.
- **On the server**, `search`, recall and the MCP `search` tool fuse several channels with
  reciprocal-rank fusion (k = 60):

| Channel | What it matches | Default |
| --- | --- | --- |
| exact | an id, alias, path or unique last segment named in the query; pinned first | on |
| lexical | BM25 over title, summary, headings and body (title weighted most) | on |
| file | path-shaped words against record paths | off unless selected |
| semantic | cosine distance on 384-dimension embeddings (all-MiniLM-L6-v2, computed locally) | off unless selected |
| temporal | records dated inside the window the question names | off unless selected |

The lexical backend is BM25 computed in SQL over a tsvector, or ParadeDB's BM25 when the
`paradedb` profile is active. `/readyz` reports which one runs. The embedding model is downloaded
into the `data` volume only when `RECALL_MODEL_DOWNLOAD=true` (default `false`); without it,
search stays lexical-only. Even with the model, the semantic channel runs only when a caller
selects it and sends a query embedding, and no client sends one today. Memory search is exact plus
lexical by default. Writing a record never calls a remote model: embeddings are computed locally.

## Writing memory

Every write passes the write-path defense before it is stored:

1. **Refusal.** Credential-shaped text and instruction-shaped text are refused.
2. **Quarantine.** Text that claims an approval, gives orders to agents, tries to move data out or
   hides characters is held as an inbox note for a person to review.
3. **Injection model** (only when paid calls are on for the bank, on lines that name a risky
   action). On an error, a timeout or a reached cap, the pattern verdict stands and the record is
   marked accordingly.

A write answers `state=committed`, `state=queued` (applied later), `state=spooled` (the server was
unreachable; sent later) or `state=already-recorded` (the same write was made before). Each write
carries an idempotency key, so a retry never writes twice.

## The code index

The daemon on your machine watches your working trees, parses changed files with tree-sitter,
and keeps files, symbols and edges in a local cache. It uploads the extracted structure of
committed trees to the server, which stores it in the repository's `code:<repo-id>` bank. Working
tree content is uploaded only when the bank's code policy allows it and you turn on
`RECALL_UPLOAD_WORKTREE`.

- **Parsed languages and formats.** The daemon parses these with a tree-sitter grammar:

  | Kind | Languages and formats | File extensions |
  | --- | --- | --- |
  | Code (11) | Python, JavaScript, TypeScript (with TSX), Java, Go, C#, Rust, Ruby, PHP, C, C++ | `.py`, `.js`/`.jsx`/`.mjs`/`.cjs`, `.ts`/`.mts`/`.cts`/`.tsx`, `.java`, `.go`, `.cs`, `.rs`, `.rb`, `.php`, `.c`/`.h`, `.cpp`/`.cc`/`.cxx`/`.hpp`/`.hh` |
  | Data and docs (5) | JSON, YAML, TOML, XML, Markdown | `.json`, `.yml`/`.yaml`, `.toml`, `.xml` and .NET project files, `.md`/`.markdown` |

  A `.h` header is parsed with the C grammar. Kotlin, Scala, Swift, Dart, Elixir, Vue and SQL files,
  Dockerfiles and Makefiles are recognised but not parsed, so they yield no symbols.
- **Repository identity** comes from the normalised origin URL, else from the root commits, else
  from the machine and path. Content is shared across branches, worktrees and machines within one
  tenant, never across tenants.
- **How code is found.** Code retrieval combines exact, lexical, file-path, and structural queries
  (symbols, callers, impact) over the symbol index with local semantic vector search
  (`code_search` `semantic` and `code_symbol` `similar`) when `RECALL_MODEL_DOWNLOAD=true` and
  symbol embeddings are built. Without the embedding model, semantic actions return empty with a
  `symbol_embeddings` degraded note, while `code_explore` and `code_context` continue using the
  remaining channels.
- **Where a code tool is answered.** Through the server, the freshest agent holding the repository
  answers over its reverse channel within the tool's deadline (3 s, or 60 s for slow actions, by
  default). Otherwise the server answers from the newest upload and names each step it could not
  run in `degraded`. `code_git` needs a checkout, so only an online agent answers it.
- **Wiki.** The repository wiki is the `memory/deep-wiki/<branch>/` tree of Markdown pages that an
  agent commits to the repository. The daemon uploads it, the server's `wiki_refresh` job indexes it,
  and `code_wiki` `ask` returns matching sections with citations in `rag` mode, or synthesizes a
  citation-verified answer in `answer` / `deep` mode via the `wiki_ask` worker role when
  `--profile worker` has a signed-in provider (falling back to `rag` with a `wiki_llm` degraded note
  otherwise). `generate`, `plan`, `page_context` and `save_page` answer `not_served`. Draft
  proposals from the `wiki_refresh` job use the same worker profile with the paid switch on.

## How agents connect

One server process answers:

- REST under `/v1/...` (the CLI and the web UI use it);
- MCP at `/mcp`: one MCP server named `civyk-recall`, with the memory tools, the `coord` tool and
  the `code_*` tools;
- the web UI at `/`, and the device login page at `/device`;
- `/healthz`, `/readyz` and `/metrics`.

**Signing a machine in.** `civyk-recall agent login --server <url>` starts a device login: you
approve the printed code in the web UI, and the machine receives its own key. The key is saved in
Windows Credential Manager, or, when that is unavailable, in a file under the data directory
`%USERPROFILE%\.civyk\memory` that only you can read. `RECALL_SERVER_URL`, `RECALL_API_KEY` and
`RECALL_TENANT` override the saved sign-in.

**Wiring agents.** `civyk-recall init` writes one MCP entry, `civyk-recall`, into each agent's
configuration, as a plan you approve by its hash before anything is written:

- By default the entry runs the stdio shim (`brain mcp`). It uses the machine's saved sign-in, so no
  key is written into any file, and it forwards to the server's `/mcp`. It adds the memory verbs
  (`brain_start`, `brain_find`, ...) and gives the `code_*` tools your working folder.
- With `--http`, agents that support HTTP MCP get the server's `<server>/mcp` directly, with the key
  read from the `RECALL_API_KEY` environment variable.

**When the server is away.** A write the server cannot take (no answer, a timeout, a 5xx) goes
into a local spool and is sent later: `civyk-recall agent spool status` shows it and
`civyk-recall agent spool drain` sends it. The stdio shim falls back to the local checkout of a
governed bank for reads.

**Coordination hooks.** For Claude Code, Codex and Antigravity, `init` also wires hooks that register
each agent session with the server and check a file edit, push or deploy against what other
sessions hold ([Cross-agent coordination](coordination.md)). They do nothing until the server has
`RECALL_COORDINATION_ENABLED=true` and the machine's owner has run `civyk-recall coord enforce on`.

## MCP protocol versions

`/mcp` serves MCP `2026-07-28` (stateless: no `initialize`, no session) and the session-based
`2025-06-18` and `2025-03-26` on the same URL. The stdio shim also accepts `2024-11-05`. On
`2026-07-28`, clients that support the Skills extension can read skills through `skills/list`,
`skills/get` and `skill://` resources from both git-mirrored `global` banks and database-backed
tenant skills (`GET/PUT/DELETE /v1/tenants/{tenant}/skills`). Details:
[MCP tools](mcp-tools.md#protocol-versions).

## FAQ

**Is it one container or several?**
Several: `postgres`, `server`, `jobs` and `ops` always, plus `worker`, `paradedb` and the HTTPS
proxy when you turn them on.

**Is it MCP or its own API?**
Both, from one server: a REST API under `/v1` and MCP at `/mcp`.

**Does it call a model when an agent writes memory?**
No. Writing and searching make no remote model call. Optional model passes (consolidation drafts,
wiki drafts, clustering, an injection check) run only in the `worker` profile and, for paid
providers, only when you turn on the paid switch.

**Can agents see each other while they work?**
Yes, through [cross-agent coordination](coordination.md): live sessions, leases on shared
resources (a deploy, a release, a branch, a set of files) with fencing tokens, intents and peer
messages, across Claude Code, Codex and Antigravity. It is off by default. The server needs
`RECALL_COORDINATION_ENABLED=true`, and each machine then opts in with `civyk-recall coord enforce
on`; until both are done nothing is asked of the server and a push or deploy behaves as before.

**Can I use it from several machines?**
Yes. One server serves every machine; each machine gets its own key from the device login and can
be revoked alone. See [Installation](install.md#reach-the-server-from-other-machines).
