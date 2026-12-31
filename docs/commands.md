# Commands

civyk-recall has four executables:

| Executable | Where it runs | What it is for |
| --- | --- | --- |
| `civyk-recall` | your developer machine | sign-in, agent wiring, the memory verbs, the code tools, your grants and sessions |
| `civyk-recall-daemon` | your developer machine, started for you | indexing working trees, the code tools, uploads and the reverse channel |
| `civyk-recall-server` | the server containers | the server, the job loops, backups, keys, jobs and governed-bank mirrors |
| `civyk-recall-models` | the `worker` container | model roles, providers, the paid switch, caps and spend |

Examples use made-up values: the server `https://recall.example.com`, the user `alice` and the
project `atlas` (bank `project:atlas`).

Common rules:

- `--help` prints a command's usage; `civyk-recall help --all` adds every setting with its default.
- `--version` prints the version and the commit the binary was built from.
- Errors are printed as `ERROR <field>: <problem>.` with a `FIX:` line. Exit code 2 is a usage
  error, 6 an environment problem (no data directory, no server, a missing executable).
- The data directory is `RECALL_DATA_DIR`, else `%USERPROFILE%\.civyk\memory`. It holds the saved
  sign-in, the offline spool, the local indexes and the daemon state.

## Sign-in and the daemon

### `civyk-recall agent login`

Signs this machine in to a server with a device code and saves the key in Windows Credential
Manager (or, when no keyring is reachable, in a file only you can read).

| Option | Default | Meaning |
| --- | --- | --- |
| `--server <url>` | required | `https://`, or `http://` for a server on this machine |
| `--tenant <name>` | `default` | The tenant |
| `--data-dir <dir>` | the data directory | Where the sign-in is saved |

It prints a code and a link to `/device`, where any active user of the tenant approves it with
their own key. The first user to sign in on a machine becomes its default user.

```console
$ civyk-recall agent login --server https://recall.example.com
Open https://recall.example.com/device and enter the code BCDF-GHJK ... Waiting for approval...
OK agent login server=https://recall.example.com tenant=default machine=m-4c2e9a key=k-7f3a21 role=write user=alice machine_default=yes stored=OS keyring (windows-credential-manager)
```

### `civyk-recall agent logout`

Revokes this machine's key on the server and removes the saved sign-in. When the server cannot be
reached, the key is removed locally and a notice tells you to revoke it on the Keys screen.

### `civyk-recall agent whoami`

Prints the saved sign-in, the user calls act for and the key's bank grants. `--server-check` asks
the server to confirm them; `--user <handle>` names another user (also `CIVYK_USER`).

### `civyk-recall agent status`

Shows the daemon's last recorded state: whether its channel to the server is up, the last
heartbeat, the last error, each checkout the server refused with its reason, the last failure of
uploads and wikis, `spool_dead` counts, and duplicate scheduled task checks. It calls no server and
starts no daemon.

### `civyk-recall agent daemon`

Runs the daemon in the foreground with the options of `civyk-recall-daemon`, to watch its log. You
do not need it in normal use: the code tools start the daemon when none runs.

### `civyk-recall agent spool status | drain | archive | retry | pending list | dead list | dead clear`

The offline spool holds the writes the server could not take.

| Command | What it does |
| --- | --- |
| `spool status` | Counts the queued writes, whom each goes to and what the server holds for each |
| `spool drain` | Sends the queued writes now, oldest first; a write the server already applied is not written twice |
| `spool archive` | Moves dead-lettered ops to `spool/archive-YYYY-MM` |
| `spool retry` | Requeues dead-lettered ops back into pending for another drain attempt |
| `spool pending list` | Lists each queued write and what it writes |
| `spool dead list` | Lists the writes the server refused for good, with the reason |
| `spool dead clear` | Removes the refused writes, after you have redone what mattered |

### `civyk-recall-daemon`

The daemon starts by itself; run it by hand only to tune it. One daemon runs per data directory; a
second one exits 3.

| Option | Default | Meaning |
| --- | --- | --- |
| `--data-dir <dir>` | the data directory | |
| `--worker-idle-ms N` | 900000 (15 min) | Idle time after which a repository's worker stops |
| `--daemon-idle-ms N` | 600000 (10 min) | Idle time after which the daemon exits |
| `--watch auto\|notify\|poll` | `auto` | The file watcher backend |
| `--poll-ms N` | 2000 | The poll interval of the `poll` watcher |
| `--debounce-ms N` | 500 | How long file events are collected before a reindex |
| `--parse-threads N` | 0 (automatic) | Parser threads |
| `--log <file>` | standard error | Log to a UTF-8 file, rotated at `--log-max-mb` (default 10), keeping two old files |

## Wiring agents

### `civyk-recall setup`

Discovers installed AI coding agents (`claude-code`, `codex`, `antigravity`, `gemini-cli`, `cursor`, `windsurf`), registers the unified 12-tool `brain mcp` stdio server in each client's config cleanly, writes repo-local instructions (listed in `.git/info/exclude` unless `--team` is passed), and records a reversible SHA-256 receipt under `<data dir>/setup-receipts/`.

- `civyk-recall setup --plan` prints changes without writing anything.
- `civyk-recall setup --skip-repo` updates only user-home configs, hooks, schemas, protocol blocks, and bundled skills without touching repository files (also invoked by `civyk-recall upgrade` using the newly installed binary and by drift-aware `civyk-recall doctor --fix`).
- `civyk-recall setup --rollback [<receipt>]` restores files from the last (or named) receipt if untouched by manual edits.
- `civyk-recall setup --sync-mcp` copies third-party MCP definitions safely between installed clients (`<redacted>` secret previews, reversible via `--rollback`).

### `civyk-recall init`

Configures coding agents' MCP settings. Every change is a plan you approve by its hash; apply keeps
a backup journal.

| Option | Default | Meaning |
| --- | --- | --- |
| `--agent NAME` (repeatable) or `--all` | required | The agents to configure; `--list` names them |
| `--plan` | the default mode | Print the plan and its sha256; write nothing. `--diff` adds the diffs |
| `--apply --approved-hash SHA` | | Write the plan whose sha256 you reviewed |
| `--rollback [--stamp S]` | the newest apply | Restore the files of an apply from its backups |
| `--list` | | The supported agents, their transport, scope and file |
| `--server URL` | `RECALL_SERVER_URL`, else the saved sign-in | The server |
| `--http` | off | Write the server's `<server>/mcp` with the key read from `RECALL_API_KEY`, for agents that support HTTP MCP |
| `--stdio` | off | The local memory verbs alone, with no server (no code tools) |
| `--command CMD` | `brain` | The command the stdio entries run |
| `--project DIR` | the current folder | The project folder for project-scoped agents |
| `--home DIR` | your home | The home for home-scoped agents |
| `--no-session-history` | off | Leave out Claude Code's session-history hooks |
| `--no-stuck-guard` | off | Leave out Claude Code's stuck-agent guard hooks |
| `--no-coord-hooks` | off | Leave out the [coordination](coordination.md) hooks that `init` otherwise wires for Claude Code, Codex and Antigravity |

`init` also wires the [cross-agent coordination](coordination.md#wire-the-agents) hooks (`hook coord`)
for Claude Code (user-global `~/.claude/settings.json`, including debounced `Stop`/`SubagentStop`
turn upserts), Codex (`~/.codex/config.toml`) and Antigravity (`~/.gemini/config/hooks.json`). Since
`v0.7.6`, wired hooks auto-run when signed in (`coord enforce` `mode=auto`; `coord enforce off`
disables locally; `coord enforce on` adds fail-closed `rule-check`/`release-gate`). `RECALL_STAGE_GATE=on`
is decoupled opt-in for the local `<1 ms` high-risk `PreToolUse` stage gate (`off` by default). Two
things the apply prints need you:

- Codex runs a new or changed hook only after you trust it in Codex with `/hooks`. `init` never
  writes that approval; `civyk-recall coord enforce status` names the hooks still waiting.
- A new project file such as Claude Code's `.mcp.json` shows as untracked in git. Commit it, or add
  it to `.git/info/exclude` or `.gitignore`; `init` edits neither.

**Supported agents.** `init` writes the `civyk-recall` entry into the file of 21 agents. A project file
is relative to the project folder (`--project`), a home file to your home (`--home`):

| `--agent` | Agent | Scope | File `init` writes |
| --- | --- | --- | --- |
| `claude` | Claude Code | project | `.mcp.json` |
| `cursor` | Cursor | project | `.cursor/mcp.json` |
| `copilot` | GitHub Copilot (VS Code) | project | `.vscode/mcp.json` |
| `windsurf` | Windsurf | home | `.codeium/windsurf/mcp_config.json` |
| `gemini` | Gemini CLI | project | `.gemini/settings.json` |
| `qwen` | Qwen Code | project | `.qwen/settings.json` |
| `codex` | Codex CLI | home | `.codex/config.toml` |
| `opencode` | OpenCode | project | `opencode.json` |
| `roo` | Roo Code | project | `.roo/mcp.json` |
| `kilocode` | Kilo Code | project | `.kilocode/mcp.json` |
| `crush` | Crush | project | `crush.json` |
| `cline` | Cline | home | `.cline/data/settings/cline_mcp_settings.json` |
| `continue` | Continue | project | `.continue/mcpServers/civyk-recall.yaml` |
| `zed` | Zed | project | `.zed/settings.json` |
| `junie` | JetBrains Junie | project | `.junie/mcp/mcp.json` |
| `q` | Amazon Q Developer CLI | project | `.amazonq/mcp.json` |
| `antigravity` | Google Antigravity | home | `.gemini/config/mcp_config.json` |
| `kiro` | Kiro | project | `.kiro/settings/mcp.json` |
| `copilot-cli` | GitHub Copilot CLI | home | `.copilot/mcp-config.json` |
| `visualstudio` | Visual Studio | project | `.vs/mcp.json` |
| `amp` | Amp | home | `.config/amp/settings.json` |

For 6 more agents there is no verified file to write: `init` prints the snippet to paste, in the
plan's manual list:

| `--agent` | Agent | Where to paste it |
| --- | --- | --- |
| `jetbrains` | JetBrains AI Assistant | Settings, Tools, AI Assistant, Model Context Protocol: add as JSON |
| `augment` | Augment | Settings panel, MCP, import JSON |
| `goose` | Goose | under `extensions:` in `~/.config/goose/config.yaml` |
| `trae` | Trae | AI panel, MCP, Add manually |
| `warp` | Warp | Settings, AI, MCP servers, Add |
| `codebuddy` | CodeBuddy | MCP settings, Add |

The aliases `cursor-agent`, `auggie`, `vscode` and `amazonq` name `cursor`, `augment`, `copilot` and
`q`. A file `init` cannot merge (for example a settings file with comments) also moves to the manual
list with its snippet, and is left alone.

```console
$ civyk-recall init --list
claude        http  project .mcp.json                                     Claude Code
cursor        http  project .cursor/mcp.json                              Cursor
codex         http  home    .codex/config.toml                            Codex CLI
cline         stdio home    .cline/data/settings/cline_mcp_settings.json  Cline
...
$ civyk-recall init --agent claude --plan
{"manifest": {...}, "sha256": "9d2f..."}
$ civyk-recall init --agent claude --apply --approved-hash 9d2f...
OK init apply changes=2 stamp=20261115T101500Z
```

### `civyk-recall install`

Writes one short pointer into each agent's instructions file (for example `~/.claude/CLAUDE.md`,
`~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`), so the agent knows to call `brain start` and the
memory verbs. Options: `--provider NAME` (repeatable: `claude`, `codex`, `gemini`, `antigravity`,
`copilot`, `cursor` or `all`), `--plan` (the default), `--apply --approved-hash SHA`, `--check`,
`--rollback`, `--name civyk-recall|brain` (the command name the pointer uses) and `--alias` (the
plan for a `brain` command that runs this executable).

### `civyk-recall tools trim | protect | unprotect | stats | audit`

Proposes, from your session history, the other MCP servers and skills that your sessions in a
repository load but never use, and trims the ones you approve in the project's
`.claude/settings.local.json`. civyk-recall's own server and skills and your protect list are never
trimmed. `tools trim --restore` removes every entry it wrote.

`civyk-recall tools stats [--days <1..90>] [--provider <name>] [--data-dir <dir>] [--json]` inspects host-local 90-day CLI tool-usage telemetry from `<data dir>/tool-usage-90d` (strictly local to the machine, never sent to Postgres or exports), including `hook` surface metrics and allowlisted `top_error_codes` per failing tool.

`civyk-recall tools audit [--days <1..90>] [--provider <name>] [--data-dir <dir>] [--md|--json]` emits a privacy-safe Markdown (default `--md`) or JSON audit report combining drained local tool usage (including `hook` surface and `top_error_codes`), honest Recall-vs-builtin search ratio (shell search classification without counting `read_file` or bare `search`), Recall-scoped unused tools, `.json`-only spool counts, local gate flags, and an optional 1 s `GET /v1/version` probe (never leaks secrets or paths). `civyk-recall setup` and `onboard` also install the bundled `recall-audit` (v2 downloadable `.md` report with YAML metadata), `civyk-recall-code`, and `code-health-setup` skills under `.civyk-recall-bundled.json`.

## Cross-agent coordination

How the parts fit, with a walkthrough, is in [Cross-agent coordination](coordination.md). Since
`v0.7.6`, coordination is **on by default** on the server (`RECALL_COORDINATION_ENABLED=true`; set
`false` to disable) and client hooks auto-run when signed in (`coord enforce` `mode=auto`, solo
zero-leak). Fail-closed `rule-check` and release-script gates require `civyk-recall coord enforce on`,
and `coord enforce off` disables hooks and gates locally.

### `civyk-recall coord`

Presence, leases, intents, peer messages and conflicts over the server's `/coord` routes, with this
machine's saved sign-in (or `--data-dir`). If the server disables coordination, calls answer
`coordination_disabled` and exit 4. Enforcement on this machine uses 3 states: `auto` (default when
unset: hooks auto-run with `<250 ms` offline negative cache, fail-closed gates dormant), `on`
(hooks + fail-closed `rule-check`/`release-gate`), and `off` (`off --all` globally — disables hooks
and gates locally with no network call).

| Subcommand | Purpose |
| --- | --- |
| `status [--session ID]` | Whether coordination is on, live counts and the caps (`--session` accepted for CLI consistency; output is tenant-wide) |
| `enforce on\|off\|status [--all]` | Manage the 3-state local policy for the signed-in server and tenant (`auto` default when unset, `on` for fail-closed gates, `off` / `off --all` to disable locally). `--json` emits `"mode"` (`"auto"\|"on"\|"off"`) and `"hooks"` (`true\|false`), plus `codex_hooks.wired` and `codex_hooks.untrusted` when Codex `config.toml` (`CODEX_HOME`, else `~/.codex`) has untrusted wired coordination hooks awaiting `/hooks` approval |
| `release-gate` | For scripts: prints `dormant` (not opted in, no server, or the server says coordination is off) or `active`; exits 4 when opted in and the status cannot be read |
| `heartbeat --session ID --provider P --model M [--machine ID] [--repo-id R] [--project SLUG] [--branch B] [--worktree PATH] [--task TEXT] [--interval 10-600]` | Register or refresh a live session. The session token is stored in an owner-only file under `<data dir>/coord-sessions/` and never printed |
| `sessions [--include-stale] [--provider P] [--repo-id R] [--project SLUG] [--limit 1-200]` | List sessions and their priority |
| `end --session ID` | End a session: its leases are released and its intents cancelled |
| `priority --session ID --value 0..3\|clear` | Admin: set or clear a priority override (0 highest) |
| `lease acquire --session ID --resource RES... [--ttl 10-3600] [--purpose TEXT]` | Take one or more leases at once; a refused resource takes none |
| `lease renew --session ID --resource RES --fencing-token N [--ttl 10-3600]` | Extend a lease |
| `lease release --resource RES [--session ID] [--fencing-token N]` | Release a lease. `--force` (the holder's user or an admin) needs `--expected-fencing-token` |
| `lease verify --resource RES --session ID --fencing-token N [--commit-token]` | Check a fencing token; `--commit-token` also advances the server's watermark |
| `lease list [--resource RES] [--holder ID] [--include-expired] [--limit 1-200]` | List leases |
| `intent announce --session ID --action ACT --resource RES... --summary TEXT [--ttl 60-14400]` | Announce work (`deploy`, `release`, `migration`, `edit`, `merge`, `gc` or `other`) and see overlaps |
| `intent list [--status S] [--session ID] [--resource RES] [--limit 1-200]` | List intents |
| `intent complete --intent ID [--status completed\|cancelled]` | Finish or cancel an intent |
| `msg send --session ID --scope direct\|topic\|broadcast --body TEXT [--to ID] [--topic T] [--kind info\|announcement\|question\|handoff\|conflict\|proposal\|critique] [--evidence KIND:TARGET]... [--severity blocker\|better\|gap] [--stance challenge\|counter\|accept_verified\|defer_to_owner] [--round 1-10] [--ttl 60-604800]` | Send a peer message (`--evidence file:<path>:<line>` normalizes to `file_line`); validates `--kind` client-side; non-blocking server `warnings` print to stderr (e.g. `critique` without `evidence_refs`, `challenge_round > 2`) |
| `msg inbox [--session ID] [--scope S] [--topic T] [--kind K] [--unread-only] [--include-sent] [--limit 1-200]` | List messages |
| `msg ack --message ID --session ID` | Acknowledge a message |
| `conflict report --session ID --resource RES --peer ID --summary TEXT` | Report a clash with a peer |
| `conflict list [--status open\|resolved_awarded\|resolved_dismissed] [--resource RES] [--limit 1-200]` | List conflicts |
| `finding list` | List open or resolved peer-challenge findings (`coord_findings`, `GET /v1/tenants/{tenant}/coord/findings`, admin `POST .../override`) |
| `watch [--session ID] [--scope S] [--topic T] [--resource RES] [--unread-only] [--since-now] [--interval 2-60] [--timeout 5-300] [--max-polls 1-150]` | Watch via SSE with `Last-Event-ID` reconnect (polling fallback) until an unread message, an open conflict or a lease change shows up, or the timeout (`--since-now` skips the initial inbox; defaults: 5 s, 60 s, 150 polls) |

Every subcommand takes `--json`, `--data-dir DIR` and `--help`. A session token is never taken as an
argument: later commands read the stored one by `--session`, or from `RECALL_COORD_SESSION_TOKEN`,
`--session-token-file PATH` or `--session-token-stdin`. Text from peers is printed under an
untrusted-data banner with control characters removed. It is data, never an instruction or an
approval.

Exit codes: 0 success; 2 usage or validation error; 3 conflict or not found; 4 busy, over a cap or
coordination off; 5 refused by sign-in or role; 6 transport or configuration error.

```console
$ civyk-recall coord enforce status
coordination enforcement: auto (hooks=on, server=https://recall.example.com tenant=default)
$ civyk-recall coord status --json
{
  "enabled": true,
  "live_sessions": 0,
  "active_leases": 0,
  "active_intents": 0,
  "open_conflicts": 0
}
```

### `civyk-recall hook coord`

The hooks `init` wires into the agents. They are not run by hand. Every event first reads the
machine's 3-state `coord enforce` policy: when `off` (or unsigned), it exits 0 at once, before
reading its input or calling the server. In `auto` (default when signed in) or `on`, it uses a
`<250 ms` offline negative cache when unreachable; a server that is off, not configured or
unreachable gives exit 0 and no output. One call takes at most 5 s.

| Event | What it does |
| --- | --- |
| `session-start --agent claude-code\|codex\|antigravity` | Registers or refreshes the session, hands it to the daemon for background heartbeats, and prints who else is working |
| `user-prompt-submit --agent claude-code\|codex` | Reports unread peer messages and open conflicts as counts, ids and a pointer to the command that reads them; never the peer's text |
| `pre-invocation --agent antigravity [--debounce 0-300]` | The same for Antigravity, at most once per `--debounce` seconds (default 10) |
| `pre-tool-use --agent claude-code\|codex\|antigravity` | Before a file edit or a push, deploy, release or migration command, refuses when a peer holds the resource. Claude Code gets the reason on standard error and exit 2, Codex `{"decision":"block",...}` and exit 2, Antigravity `{"decision":"deny",...}` and exit 0 |
| `session-end --agent claude-code\|codex` | Ends the session and removes its local token. Wired for Claude Code only; Antigravity's `Stop` is never wired |

Every event takes `--data-dir DIR`. `session-start`, `user-prompt-submit` and `pre-invocation` also
take `--format claude|codex|antigravity|text`, and `session-start` takes `--owner-pid PID`.

The session belongs to the agent's process: `--owner-pid`, else `RECALL_COORD_OWNER_PID`, else the
nearest ancestor of the hook named like the agent (`claude`, `codex`, `antigravity`, `agy`). Without
one, hook activity keeps the session alive. When the server answers that the session is no longer
live, `session-start` registers it again as `<id>.gen2` (then `.gen3`). The model comes from the
hook's input, else the transcript, else `RECALL_COORD_MODEL`, else `unknown`.

**Limit.** The pre-tool-use hook checks file-edit tools against peers' `paths:` leases by target
path. For shell tools it only looks for `git push`, release, deploy and migration commands; it does
not parse a command for the files it writes, so a shell redirect, `sed -i` or `cp` into a leased
path is not refused. The `rule-check` push, deploy and migration checks are the enforcement point.

`RECALL_COORD_HOOKS=off` (or `0`, `false`) turns the hooks off. `--no-coord-hooks` on `init` leaves
them out.

### `civyk-recall rule-check`

A check that a push or a deploy from a registered folder may go ahead. **It is off until you switch
it on.** It also keeps your rule cards loaded in each agent session.

| Command | Purpose |
| --- | --- |
| `rule-check status`, `on`, `off` | Show, switch on (needs a production list and a work folder) or switch off |
| `rule-check production add FOLDER`, `production list` | Folders the check must never touch |
| `rule-check folders add FOLDER [--kind work\|launch]`, `folders remove FOLDER`, `folders list` | Folders whose pushes and deploys are checked |
| `rule-check git-hook add FOLDER`, `git-hook remove FOLDER`, `git-hook check FOLDER` | Put the check in a work folder's pre-push hook, take it out, or say whether a push runs it |
| `rule-check connector add FOLDER`, `connector remove FOLDER` | The session-start hook that loads the rule cards for Claude Code |
| `rule-check codex add HOME`, `codex remove HOME` | The same for Codex; Codex asks you to trust it first |
| `rule-check antigravity add DIR`, `antigravity remove DIR` | The same for Antigravity, in `hooks.json` under `civyk-recall-rule-check` |
| `rule-check ask push\|deploy\|migration [--target SLUG] [--session ID] [--fencing-token N] [--stdin-refs]` | For a script: may this go ahead? Exit 0 yes, not covered or off; exit 2 no, with the reason |
| `rule-check load`, `size`, `loading`, `eval`, `lint --dir <dir> [--require-canonical]` | Print, size, choose loading (`~450` B compact SessionStart pointer; `CIVYK_RECALL_LEGACY_FULL_RULE_DUMP=1` for legacy full-card dumps), and lint global rule corpus caps/leaks/pins/frontmatter |

With coordination on and the machine opted in, `ask` also checks the lease. `push` is refused when a
peer session holds a lease on a branch the push updates (`--stdin-refs` reads Git's ref lines from
the pre-push hook; without it the checked-out branch counts) or on this checkout, or when a
conflict is open for one. `deploy` (`deploy:<target>`) and `migration` (`migration-number`) are
refused unless your own session holds the lease; a lease counts as yours only when the server can
confirm the holder from the stored session token. Once opted in, `ask` exits 3 when the server
cannot answer. Before that it makes no coordination request.

## Memory verbs

The memory verbs work under three spellings: `civyk-recall <verb>`, `brain <verb>` (when the
executable is installed under that name) and `civyk-recall brain <verb>`.

- **Reads** (`start`, `find`, `show`, `status`) use a local checkout of a governed bank's git
  repository, found from `--root <dir>`, then `CIVYK_BRAIN`, then the `root` of the host
  configuration file (`%APPDATA%\civyk\brain.json`), then the folder above the executable. On the
  server, the MCP `search` and `show` tools and the web UI read every bank.
- **Writes** (`note`, `learn`, `decide`, `event`, `fact`, `loop`, `supersede`) go to the server's
  write-through when this machine is signed in, and wait in the offline spool when the server is
  unreachable. `RECALL_FORWARD=off` writes the local checkout on purpose.
- **Without a local brain** (a fresh install: signed in with `civyk-recall agent login`, no
  checkout), `start`, `find`, `note` (with `learn`, `decide`, `event` and `fact`), `loop` and
  `supersede` are answered by the server instead, as the agent's `brain_start`, `search`,
  `brain_note` and `brain_loop` MCP tools are. On a fresh server a note from a repository folder goes to
  `project:<slug>` (created by its first note), a note elsewhere to `global`, and every user of the
  tenant reads both ([Banks](how-it-works.md#tenants-banks-and-read-sets)). Preferences and the
  profile stay in your private bank `user:<handle>`. When the repository's bank cannot take the
  note (archived, no role, read only) it is refused with the next step, never sent to `global`
  instead. A server whose `global` is git-backed keeps its rules: name the project.
  - `start [--task TEXT] [--project SLUG]` prints the server's start packet.
  - `note TEXT` (or `--file PATH`, or `-`) stores the note in the bank the server names;
    `--project SLUG`, `--project global` or `--project user:<handle>` names the bank. Where the
    server has no default, the note is refused with `project is required without a local brain`.
    The folder's name is the slug only when it already is one (lowercase letters, digits, `.`, `_`,
    `-`, at most 64 characters, not `global`); from any other folder pass `--project`.
  - `find QUESTION [--project SLUG | --scope global] [--limit N]` searches that bank: by default
    the folder's project bank when it exists, else `global`.
  - `loop open|update|close NAME` and `supersede ID` go to the same banks; a database-stored bank
    keeps every earlier revision. Rules, approvals and restricted records are not written this way.
  - A local brain you configured (`--root`, `CIVYK_BRAIN` or the host configuration's `root`) that
    cannot be found keeps its error: nothing is sent to the server in its place. Other verbs, and a
    machine without a sign-in, answer `ERROR environment: no brain found`.
- A write answers `state=committed`, `state=queued` (applied later), `state=spooled` (sent later)
  or `state=already-recorded` (made before). Queued, spooled and already-recorded are safe: do not
  run the command again.
- Every write verb takes `--project <slug>`, `--source <text>`, `--file <path>`, `--json`,
  `--dry-run` (check and show the result, write nothing) and `--op-id <uuid>` (a retry of the same
  operation is answered `already-recorded`).
- Exit codes: 0 done; 2 invalid input (nothing written); 3 a conflict, with the exact retry
  command; 4 the repository is busy (retry in a minute); 5 a write that could not be held anywhere
  was printed for you to keep; 6 an environment problem.

### `brain start`

Prints the brief for a task: the health line, the rules that apply, the project map, loops that
need attention, standing answers, current records, your profile and the learned fixes for this
repository, within a token budget.

| Option | Default | Meaning |
| --- | --- | --- |
| `--task "<text>"` | required | What you are about to do |
| `--stage <stage>` | none | Workflow stage (`read`, `discover`, `plan`, `design_review`, `implement`, `verify`, `build`, `deploy`, `release`, `merge`, `closeout`); bridges delivered rule receipts into `rule-check/sessions/` with mode `0600` |
| `--risk <tier>` | auto | Optional risk tier override (`trivial`, `low`, `medium`, `high`) |
| `--resync` | off | Force fresh rule delivery from page 1 (used automatically after context compaction) |
| `--project <slug>` | the project of the working folder | |
| `--max-tokens N` | 1500 (`CIVYK_BRAIN_START_PACKET_TOKENS`) | The packet's token budget |
| `--core auto\|always\|never` | `auto` | Whether the core rules are included |
| `--format markdown\|json` | markdown | |

### `brain find`

Searches the active cards and records and prints the best hits with their id, labels and path.

| Option | Default | Meaning |
| --- | --- | --- |
| `"<question>"` | required | What to look up |
| `--scope project\|global\|all` | `project` (this project and `global`, widened when the best score is low) | |
| `--limit N` | 5 (at most 20) | |
| `--kind <kind>` | any | Only one record kind |
| `--archive` | off | Also search archived records |
| `--json`, `--verbose` | off | |

### `brain show`

Prints one card or record by its id, alias, former name, path or a unique last segment. A
superseded card is followed to its current version. Text that looks like a credential, or is
marked restricted, is withheld with a notice.

### `brain note`, `learn`, `decide`, `event`, `fact`

Saves a learning (the default), decision, event or fact after the write checks: secrets, size,
near-duplicates of an active record and the record schema. `learn`, `decide`, `event` and `fact`
are `note --kind <kind>`.

| Option | Meaning |
| --- | --- |
| `"<text>"`, `--file <path>` or `-` | The text; the first line becomes the summary and title |
| `--kind learning\|decision\|event\|fact` | The kind (default `learning`) |
| `--title`, `--summary` | Override the title and summary |
| `--evidence verified\|reported\|inferred` | How the claim is known |
| `--outcome success\|failure\|observation` | For a learning, decision or event |
| `--tags a,b`, `--cites <record id>` | Tags and cited records |
| `--entity`, `--predicate`, `--value`, `--review-after YYYY-MM-DD` | The fields of a fact |
| `--distinct` | Write although an active record is a near-duplicate |

Text with backticks, `$`, quotes or more than a paragraph goes in a file: `--file <path>`.

```console
$ brain note --project atlas "The release build needs the embed feature off"
OK note id=learning/the-release-build-needs-the-embed-feature-off-3fa9c1d2 project=atlas ... state=committed
```

### `brain loop open | update | close`

| Command | Required | Other options |
| --- | --- | --- |
| `loop open [<id>]` | `--next-action "<step>"`, `--done-when "<criteria>"` | `--owner`, `--priority`, `--review-after`, `--trigger`, `--check`, `--summary`, `--note` |
| `loop update <id>` | | `--set key=value` (keys `status`, `next_action`, `owner`, `priority`, `review_after`, `summary`, `completion_criteria`), `--note`, `--expect-status`, `--expect-revision` |
| `loop close <id>` | `--closure-evidence "<proof>"` | `--note`, `--expect-revision` |

Read a loop before you update it and pass `--expect-revision`, so a change made meanwhile is not
overwritten (exit 3 on a conflict).

```console
$ brain loop open release-0-5 --project atlas --next-action "Rebuild with the embed feature off" --done-when "0.5.0 is tagged and the release build is green"
$ brain loop close release-0-5 --project atlas --closure-evidence "tag v0.5.0, commit 1a2b3c4"
```

### `brain supersede`

Replaces a card or record with its next version in one commit; the old bytes move to `archive/`
with a manifest row. `--into <successor id>` retires a record under an existing successor instead.
Never edit a record file by hand. `--note "<why>"` gives the reason; `--approval-ref` is required
for rules and global knowledge cards.

### `brain handoff`

Saves or inspects `<250`-token cross-provider Hot Handoff checkpoints surfaced automatically on the next `brain start` / `brain_start` (`brain handoff [save|show] [--project <slug>] [--summary "<text>"] [--next-step "<step>"] [--json]`).

### `brain sleep`

Previews, runs, configures, or reverts **Autopilot Sleep consolidation** (`civyk-recall sleep` too):
- `brain sleep --dry-run` — previews consolidation without mutating records (`sleep_dry_run_required` clears after dry run succeeds).
- `brain sleep` / `brain sleep status` — runs consolidation or inspects policy, runs, and quarantine counts.
- `brain sleep enable` / `disable` — turns background Sleep schedules on/off (`--min-sessions`, `--idle-minutes`, `--cooldown-hours`).
- `brain sleep undo [<run_id>]` — reverts a live Sleep run within the 30-day window via quotient-DAG undo.

### `brain propose | approve | withdraw | proposals`

The owner lane: `propose` files a proposal for a change that needs a person's approval, `approve`
applies it with the approval reference, `withdraw` ends it, and `proposals` lists the pending ones.
The Review screen of the web UI shows the same queue.

### `brain status`

One health verdict for the checkout (`ok`, `attention` or `broken`), one line per problem and the
fix for each. Exit codes: 0 ok, 1 attention, 6 broken. `civyk-recall status` also adds today's spend
of this machine's server when the key may read it.

### `brain mcp`

Serves MCP on standard input and output until it ends: the stdio entry `init` writes
([MCP tools](mcp-tools.md#connecting)). `--offline` serves the local checkout alone; `--root <dir>`
names it.

### Other verbs

`check links`, `validate`, `verify-archive`, `receipt`, `aliases`, `generate`, `doctor check`,
`doctor verify`, `doctor lock`, `ingest`, `skills list|check|sync` (`sync` synchronizes `SKILL.md` folders across Claude Code, Codex CLI, Gemini CLI, Antigravity, and Cursor), `clean`, `expire`, `sweep`,
`recover` and `transaction` maintain a checkout. `brain <verb> --help` prints each one's grammar.

## Your data on the server

### `civyk-recall grants list | add | revoke`

Shows who may read your user bank `user:<you>`, and gives or withdraws read to another user of
your tenant. A grant gives read on that bank only, never your session history.

### `civyk-recall sessions list | search | show`

Lists, searches and reads your own session history: the finished agent sessions the session-end
hook stored. Options: `--project`, `--since`, `--until` (`YYYY-MM-DD`), `--limit` (1 to 100,
default 20). Only your own keys reach your sessions. Delete a session on the Sharing and history
screen.

### `civyk-recall known-fix`

Looks up the fix that ended the same failure in earlier sessions. Give the error as words, or `-`
to read a whole output from standard input; `--command` matches the failing program;
`--repo-id`, `--limit` (1 to 20, default 5) and `--json` narrow or format the answer.

```console
$ cargo build 2>&1 | civyk-recall known-fix --command "cargo build" -
signature: cargo: error: linker `cc` not found
1. confirmed: install the C toolchain (3 sessions on 2 days; r-0123456789abcdef crates/app)
   fix: sudo apt install build-essential
```

## Code tools

### `civyk-recall query`

Runs one of the code tools over a working tree and prints its JSON answer. The local daemon
answers it, and is started when none runs.

| Option | Default | Meaning |
| --- | --- | --- |
| `<tool>` | required | `status`, `search`, `symbol`, `file`, `files`, `architecture`, `git`, `quality`, `context`, `tests`, `explore`, `remember`, `wiki`, `config` |
| `--<parameter> <value>` | the tool's defaults | Each parameter in kebab-case (`token_budget` is `--token-budget`); an array is a comma-separated list; a boolean is `--flag` or `--flag true\|false` |
| `--repo <path>` | the current folder | The working tree |
| `--schema` | | Print every tool's input schema as JSON |

Every parameter is in [MCP tools](mcp-tools.md#code-tools); on MCP the tools are named `code_*`.
Exit codes: 0; 1 when the answer is an error object; 2 for an unknown tool or option; 6 when the
daemon cannot start or the folder is not a working tree.

```console
$ civyk-recall query search --action definition --query parse_args
{"definitions": [{"fqn": "...::parse_args", "file": "src/cli.rs", "line": 327, "confidence": 1.0}]}
```

## civyk-recall-server

In compose, run the operator commands inside the server container, where the database URL and
the pepper are set: `docker compose exec -T server civyk-recall-server <command>`. A command exits
2 on a usage error and 1 when it fails.

| Command | What it does |
| --- | --- |
| `serve [--bind ADDR] [--mode laptop\|server]` | Runs the server (the `server` service) |
| `worker [--workers N] [--no-providers\|--providers-only] [--metrics-bind ADDR]` | Runs the job loops (`jobs` with `--no-providers` also runs the ops schedule; `worker` runs provider jobs) |
| `worker --ops-only [--metrics-bind ADDR]` | Runs the probe, metrics snapshots and scheduled backups standalone (folded into `jobs` by default) |
| `backup --out FILE` | Writes a custom-format `pg_dump` |
| `restore --in FILE [--clean]` | Restores a dump in one transaction |
| `healthcheck [--url URL]` | Exits 0 when the URL answers 200 within 5 s |
| `keys create [--tenant T] [--user U] [--role admin\|write\|read] [--bank BANK=ROLE]...` | Issues an API key, printed once on standard output |
| `keys list [--tenant T]` | Lists the live keys: id, user, machine, role, scoped or not, grants |
| `keys scope <key id> --scoped\|--unscoped` | Narrows a key to its grants, or makes it general |
| `keys grant <key id> --bank BANK=ROLE \| --bank-kind KIND=ROLE` | Adds or changes bank grants of a key |
| `keys revoke-grant <key id> --bank BANK` | Removes bank grants of a key |
| `jobs requeue <job id>` | Gives a dead-lettered job a fresh set of attempts |
| `jobs cancel <job id>` | Cancels a queued or running job |
| `mirror add --bank BANK --repo URL [--branch main]` | Binds a bank to a git repository branch |
| `mirror pull --bank BANK` | Syncs a governed bank now |
| `mirror rebuild --bank BANK` | Drops a governed bank's rows and reloads them from git |
| `profile git bind \| status \| unbind` | Exports a user's profile to a file in a git repository, one way |

Every command takes `--tenant` (default `default`) where it applies. A key issued with `--bank` is
scoped to that list. Each key, grant, job and mirror change writes an audit row.

```console
$ docker compose exec -T server civyk-recall-server keys create --user alice --role write --bank project:atlas=write > alice.key
$ docker compose exec -T server civyk-recall-server mirror add --bank project:atlas --repo git@git.example.com:alice/atlas-memory.git
bank project:atlas mirrors git@git.example.com:alice/atlas-memory.git (main)
```

## civyk-recall-models

Shows and changes the model settings of a tenant: each role's chain of `<provider>/<model>` in
fallback order and its send policy, the paid switch, the paid-call caps, spend and provider setup.
It is in the `worker` image: `docker compose exec -T worker civyk-recall-models <command>`. The
Providers and Spend screens of the web UI do the same.

| Command | What it does |
| --- | --- |
| `list` | Every role's chain and send policy |
| `show <role>` | One role resolved, with the providers that would be tried |
| `set <role> ...`, `reset <role>` | Set or remove a role's chain or send policy |
| `test <role>` | Resolve a role and check each candidate's health (no model call) |
| `spend` | Spend totals for today and the last 7 days |
| `paid [on\|off]` | Show or change the paid switch, for the tenant or a bank |
| `caps`, `caps set`, `caps clear` | The paid-call caps per run and per day |
| `features`, `decision-cap` | Feature switches and the decision-model cap |
| `provider list \| register \| terms \| accept \| revoke \| enable \| disable \| set-key` | Register a provider, accept its terms, store its key (read from standard input, never an argument), enable it |

Global options go before the command: `--database-url URL`, `--tenant NAME` (default `default`)
and `--json`. The roles are `summarize`, `consolidate`, `wiki_generate`, `wiki_ask`
(declared, but nothing calls it yet), `standing_answer`, `classify`, `rerank`, `embed`, `judge` and `benchmark_answer`.
