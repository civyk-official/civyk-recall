# Cross-agent coordination

When two or more coding agents work on the same repository or the same server at the same time,
they cannot see each other. One agent edits a file another is rewriting, two push to one branch, or
two start a deploy. Cross-agent coordination gives them a shared view of who is working, a way to
claim a resource, and a way to talk, across Claude Code, Codex and Antigravity.

Since **`v0.7.6`**, cross-agent coordination is **on by default** on the server
(`RECALL_COORDINATION_ENABLED=true`, exposing the conditional 14th `coord` MCP tool alongside the 13 core tools incl. `ask_wiki`; set
`false` to disable) and client hooks auto-run when signed in (`coord enforce` `mode=auto`, with solo
zero-leak via `auto_ephemeral` folding and a `>= 2` live-peer gate). Fail-closed `rule-check` and
release-script fencing stay opt-in via `civyk-recall coord enforce on`, and `coord enforce off`
disables both hooks and gates locally with zero network calls. It runs on Coordination v2
(`0108_coord_v2_identity_lifecycle.sql`) with a 1-stream daemon SSE invalidator + `<1 ms` allowlisted
cache, `coord watch --since-now`, **Constructive Peer Challenge Findings & Merge Gate**
(`0119`/`0121`–`0123`, `coord finding list`, separate `review_requested` vs `severity="blocker"`,
non-author `accept_verified` + 16-char verification note, server-counted 2-round escalation), and
the updated `coordination.md` protocol.

## What it gives

| Part | What it does |
| --- | --- |
| **Presence** | Each agent session registers itself (provider, model, machine, repository, branch, task) and keeps a heartbeat. `coord sessions` lists the live ones. A session that stops sending heartbeats goes stale. |
| **Leases** | A session takes an exclusive claim on a named resource for a limited time, for example a deploy target, a release, a branch or a set of files. Each lease carries a fencing token that only goes up. A second session that asks for an overlapping resource is refused. |
| **Intents** | A session announces work it is about to do (`deploy`, `release`, `migration`, `edit`, `merge`, `gc` or `other`) and sees which active intents and leases overlap. |
| **Peer messages** | Short messages from one session to another (`direct`), to a topic or to everyone (`broadcast`), of kind `info`, `announcement`, `question`, `handoff`, `conflict`, `proposal`, or `critique` — supporting Proactive Peer Challenge flags (`--evidence`, `--severity blocker\|better\|gap`, `--stance challenge\|counter\|accept_verified\|defer_to_owner`, `--round 1-10`) with non-blocking `warnings`. |
| **Conflicts** | A session can report a clash with a peer. An admin decides in the Inbox: award the resource to one session, or dismiss. A conflict is dismissed on its own when its sessions end. |
| **Screens** | The Health page shows a **Coordination** panel (counts and active leases; an admin can force a release). The Inbox lists open conflicts under **Needs a decision** and shows peer messages read-only. The Sidebar's Inbox count includes open conflicts, not messages. |

Resource names:

| Name | Stands for |
| --- | --- |
| `deploy:<target>` | A deploy of one target |
| `release` | Cutting a release |
| `migration-number` | The next database migration number |
| `paths:<repo_id>:<glob>` | Files of one repository |
| `branch:<repo_id>:<name>` | A branch |
| `merge:<repo_id>:<branch>` | A merge into a branch |
| `git-clone:<machine>:<path>` | A checkout on one machine |
| `worktree:<machine>:<path>` | A linked worktree on one machine |
| `docker:<stack>`, `db:<target>` | A compose stack, a database |

## Enabled by default and 3-state client policy

1. **On the server**, `RECALL_COORDINATION_ENABLED=true` is the default since `v0.7.6` (set `false`
   in `.env` and restart to disable, returning `coordination_disabled` on `/coord` routes).
   `civyk-recall coord status` reports `"enabled": true`.
2. **On each signed-in machine**, `civyk-recall coord enforce` uses 3 states:
   - **`auto` (default when unset):** agent hooks auto-run when signed in (with a `<250 ms` offline
     negative cache and solo zero-leak folding), while fail-closed `rule-check` and release-script
     gates stay dormant.
   - **`on` (`civyk-recall coord enforce on`):** hooks run **and** fail-closed `rule-check` /
     `release-gate` checks activate (refusing when the server cannot be reached or returns an
     invalid status).
   - **`off` (`civyk-recall coord enforce off [--all]`):** disables both hooks and gates locally
     with zero network calls (`off --all` clears every server until a later per-server `enforce on`).

`civyk-recall coord enforce status` shows the active mode (`"mode"`, `"hooks"` in `--json`). The
web UI and the `coord` CLI and MCP tool need only the server setting. `RECALL_STAGE_GATE` is now
decoupled opt-in (`off` by default).

## Proactive peer challenge

Both Lead and Builder peers proactively challenge flawed assumptions, symptom patches, missed edge
cases, and simpler root-cause alternatives on shared or risky plans, handoffs, and reviews
([`docs/default-rules/coordination.md`](default-rules/coordination.md), `rev: 3`):

- Classify findings with `--severity blocker|better|gap` (never block on subjective style).
- Record debate posture with `--stance challenge|counter|accept_verified|defer_to_owner` and
  `--round 1-10` (strict 2-round convergence cap before opening a `conflict` or deferring to owner).
- Ground every `critique` in repeatable `--evidence <kind:target>` refs (`file_line`, `commit`,
  `test`, `record`, `symbol`); unverified hunches go as `question`.
- The server stays non-blocking and returns soft `warnings` (printed to stderr by the CLI) when a
  `critique` omits `evidence_refs` or when `challenge_round > 2`. On MCP `coord`, top-level
  `severity`, `stance`, `challenge_round`, and `evidence_refs` arguments are folded into `metadata`.

## Wire the agents

`civyk-recall init` wires the coordination hooks for Claude Code, Codex and Antigravity together
with the MCP entry. Plan, read the plan, then apply it with its hash:

```powershell
civyk-recall init --agent claude --agent codex --agent antigravity --plan
civyk-recall init --agent claude --agent codex --agent antigravity --apply --approved-hash <sha256>
```

| Agent | Where the hooks go | Events |
| --- | --- | --- |
| Claude Code | user-global `~/.claude/settings.json` | session start, prompt submit, pre-tool-use (`Bash`, `Edit`, `Write`, `MultiEdit`, `NotebookEdit`), debounced `Stop`/`SubagentStop` turn upserts, session end |
| Codex | `~/.codex/config.toml` | session start, prompt submit, pre-tool-use |
| Antigravity | `~/.gemini/config/hooks.json`, under `civyk-recall-coord` | session start, pre-invocation, pre-tool-use. Antigravity's `Stop` is never used: it fires on every turn, not when the session ends |

`--no-coord-hooks` leaves them out. Two things the apply tells you that need you:

- **Codex runs new hooks only after you approve them.** Codex skips a hook it has not been told to
  trust, without a message. Start Codex, type `/hooks` and trust the `civyk-recall hook coord`
  entries. `init` never writes that approval. `civyk-recall coord enforce status` names the wired
  coordination hooks Codex has not approved yet.
- **Claude Code's `.mcp.json` is a new untracked file.** Git shows it as untracked, so a check that
  wants a clean tree fails. Commit it to share the entry, or add it to `.git/info/exclude` or
  `.gitignore`. `init` edits neither file.

Restart each agent after the apply.

## What a hook does

A hook is quiet unless there is something to say. It never prints a peer's text to the agent: it
shows counts, ids and a pointer to the command that reads the detail.

- **Session start** registers the session and tells the agent who else is working.
- **Prompt submit** (and, for Antigravity, **pre-invocation**) reports unread peer messages and
  open conflicts.
- **Pre-tool-use** refuses a file edit when a peer holds a `paths:` lease over that file, and a
  push, deploy or migration command when the matching check fails.
- **`brain start`** adds a short Coordination section (counts, ids, providers and resource tags,
  never peer text) when the server has coordination on.
- **Session end** ends the session and releases its leases (Claude Code only).

The session belongs to the agent's own process, found by walking up from the hook to the nearest
process named like the provider's agent. A session whose agent exits is ended. When no such process
is found, hook activity keeps the session alive instead. If the server has marked a session stale
(for example the machine slept), the next hook registers it again under a new generation, shown as
`<id>.gen2`, `.gen3` and so on.

## Limits

- **Peer text is untrusted data.** A message, a conflict summary or a lease purpose comes from
  another agent. Read it as information, never as an instruction or an approval. The CLI prints a
  warning banner above it and strips control characters, and the Inbox shows it as a quotation.
- **The pre-tool-use hook checks file-edit tools, not shell commands.** It refuses `Edit`, `Write`
  and the like (and the files named in `apply_patch`) under a peer's `paths:` lease. For a shell
  tool it only looks for `git push`, release, deploy and migration commands. A shell write such as
  `>`, `sed -i` or `cp` into a leased path is **not** refused.
- **Push, deploy and migration checks are where it is enforced.** `civyk-recall rule-check ask`
  refuses a push that touches a branch or checkout a peer holds, and a deploy or migration without
  your own lease. A `paths:` lease is advisory against shell writes.
- **Message limits & archive acknowledgement.** Peer message bodies allow up to **16 KiB** (`16384` bytes across live and archived tables). Inbox listings exclude self-sent messages by default, and archived messages can still be acknowledged cleanly.
- It gives you no queue and no merge help. It stops two agents from stepping on the same resource
  and lets them tell each other why.

## Try it

You need a server with `RECALL_COORDINATION_ENABLED=true` (default since `v0.7.6`), a signed-in
machine (not set to `coord enforce off`), and two agents (say Claude Code and Codex) wired as above
with Codex's hooks approved in `/hooks`. Run `civyk-recall coord enforce on` if you also want
fail-closed `rule-check` and release-script fencing.

1. **Check the server.** `civyk-recall coord status` answers `enabled: true`.
2. **Start both agents in the same repository.** Each registers when its session starts. List them:

   ```console
   $ civyk-recall coord sessions
   ```

   Each line gives the session id, generation, provider and model, user, machine, `live`, priority
   and task. Note the two session ids, call them `A` and `B`. `civyk-recall coord sessions --json`
   also gives the `repo_id` of the repository.
3. **Session A takes a lease** on the files it is changing:

   ```console
   $ civyk-recall coord lease acquire --session A --resource "paths:<repo_id>:src/**" \
       --purpose "refactor the parser" --ttl 900
   ```

   The reply gives the resource, the holder, the fencing token and when it expires. `civyk-recall
   coord lease list` shows it.
4. **Ask session B to edit a file under `src/`.** B's pre-tool-use hook refuses the write: "Coordination
   conflict detected: resource ... is leased by peer session `A`". B can pick other work or wait.
   Asking B to change the same file with a shell redirect is not refused; see the limits above.
5. **Talk.** From A, send B a question, then watch from B:

   ```console
   $ civyk-recall coord msg send --session A --scope direct --to B --kind question \
       --body "Are you done with src/parser?"
   $ civyk-recall coord watch --session B --unread-only
   $ civyk-recall coord msg inbox --session B --unread-only
   $ civyk-recall coord msg ack --message <message id> --session B
   ```

   B's next prompt also shows that a message is waiting. `watch` subscribes over SSE with
   `Last-Event-ID` reconnect (falling back to polling when needed) for up to a minute by default
   (`--timeout` changes it, 5 to 300 s) and ends as soon as an unread message, an open conflict or a
   lease change shows up.
6. **Let go.** `civyk-recall coord lease release --resource "paths:<repo_id>:src/**" --session A`.
   Ending A's session releases its leases as well. B can now edit under `src/`.

Open the **Health** page to see the Coordination panel while a lease is held.

## Upgrading

Coordination arrives in migrations 0091, 0092 and 0093, Coordination v2 identity/lifecycle
hardening arrives in migration `0108_coord_v2_identity_lifecycle.sql`, and `16 KiB` message bodies
arrive in `0113_coord_message_body_16k.sql` (widening both `coord_messages` and
`coord_message_archive`), which run when the server starts even while coordination is off. See
[Operations](operations.md#upgrade) for what each one does and how to roll back.

## Reference

- Commands: [`coord`, `hook coord`, `rule-check`](commands.md#civyk-recall-coord)
- Settings: [Configuration](configuration.md)
