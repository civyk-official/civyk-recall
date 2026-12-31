---
id: global/rules/recall-workflow
status: active
rev: 7
updated: 2026-12-31
summary: "Mandatory 11-stage protocol, top-down MCP tool ladder (incl. ask_wiki), stage-to-tool playbook, and wiki workflows"
scope: global
level: inline
---
# Recall Workflow

## Mandatory Stage Protocol

1. **Start:** Call `brain_start(task="...", stage="read|discover|plan|design_review|implement|verify|build|deploy|release|merge|closeout")` (optional `risk="trivial|low|medium|high"`) before starting work.
2. **Paginate:** If `next_cursor != null`, fetch every remaining page (`cursor=...`) before acting — MUST NOT skip rules.
3. **Escalate:** Re-call `brain_start` on every new task, peer handoff pickup, stage escalation (`discover` -> `plan` -> `design_review` -> `implement` -> `verify` -> `build` -> `deploy`), and post-compaction resume (`resync=true`).
4. **Closeout:** High-risk stages (`deploy`, `release`, `merge`) set `closeout_required: true`. Call `brain_start(task="...", stage="closeout", artifacts=[...])` before replying when `closeout_required` is true.
5. **Persist:** Save durable decisions/fixes with `brain_note` and open follow-ups with `brain_loop` before finishing. Use `profile` for lasting user preferences only (no secrets, identity data, procedures, or task progress).

*Examples:* Read-only Q&A -> `stage="read"`. Unfamiliar problem -> `stage="discover"`. Design check -> `stage="design_review"`. Feature edit -> `stage="implement"`. Release deploy -> `stage="deploy"`, then `stage="closeout"` before replying.

## Top-Down Tool Decision Ladder (14 Default Tools: 13 Core + `coord`)
<!-- routing: stages=read,discover,plan,design_review,implement,verify -->

Pass `repo_root` or `repo_id` on indexed repos. All 5 `code_*` tools and `ask_wiki` are **strictly read-only**. `/mcp` exposes **14 tools by default** (13 core + `coord`); setting `RECALL_COORDINATION_ENABLED=false` leaves the 13 core tools. Separately, the `coordination` rule card is injected only when a coordination session is active. Start at the highest rung that answers the question; move down only when a rung lacks coverage or returns `degraded`:

| Rung | Need | Preferred tool | Built-in wins when |
|---|---|---|---|
| 1 | Prior memory, rules, preferences, sessions | `search` -> `show`, `sessions`, `profile` | No built-in substitute for memory |
| 2 | Synthesized subsystem or architecture | `ask_wiki` (`mode="rag"|"answer"|"deep"`) & `code_context(action="architecture")` | Already holding target symbol |
| 3 | Concept, file, or outline localization | `code_search` (`explore`, `symbols`, `definition`, `outline`, `files`, `code`, hybrid `semantic` with `include_tests=false` default) | Exact literal or env key in known file |
| 4 | Call stack, body, blast radius, tests | `code_symbol` (`flow`, `callers`, `callees`, `detail` w/ batch `fqns`, `references`, `hierarchy`, `similar`, `impact`) & `code_tests` (`for_file`, `recommended`, `code_for_test`) | Running the test command itself |
| 5 | Exact lines or non-indexed files | Built-in `Read` / `Grep` / `Glob` | Reading lines verbatim before editing, exact counts, logs, scratch, or Recall offline |

On timeout, `host_offline`, `index_warming`, or `degraded` output, check `code_status` once, fall back immediately without looping, and note the coverage gap. MUST NOT re-read unchanged files already in context.

## Stage-to-Tool Playbook
<!-- routing: stages=read,discover,plan,design_review,implement,verify -->

Match Recall tools to the active stage before reading files or grepping:

| Stage / task | Primary Recall calls | Practical guidance |
|---|---|---|
| `discover`, `plan`, `design_review` | `search` → `show`, `sessions`, `profile`; `ask_wiki(query=..., mode="answer"\|"deep"\|"rag")`; `code_context(action="architecture", sub_action="components"\|"dependencies")`; `code_context(action="task", task=...)` | Start with prior memory and wiki/architecture before opening files; use domain/symbol terms (not generic verbs) in `task`. Run `code_symbol(action="impact"\|"flow", fqn=...)` to map blast radius before finalizing a design. |
| `implement` | `code_search(mode="explore"\|"symbols"\|"definition", query=...)`; `code_search(mode="outline", path=...)`; `code_search(mode="files")`; `code_symbol(action="flow"\|"callers"\|"callees"\|"detail"\|"references"\|"hierarchy", fqn=...)` | Copy `fqn` verbatim from `code_search` (batch `fqns` in `detail`; default `include_tests=false` keeps call stacks focused). Reserve `Read`/`Grep` for verbatim edit anchors, exact literal/env counts, or non-indexed files. |
| `verify` (tests & review) | `code_tests(action="for_file", path=...)`; `code_tests(action="recommended", changed_files=[...])` (or omit args with a local checkout); `code_tests(action="code_for_test", path=...)`; `code_symbol(action="callers", fqn=..., include_tests=true)`; `code_context(action="delta", base_branch="<branch-or-sha>")`; `code_symbol(action="impact"\|"flow", fqn=...)` | `for_file` and `recommended` (`changed_files`, or omit args when a local checkout is accessible to inspect uncommitted `worktree` changes) list Rust inline unit tests (`.rs`) and prioritized external tests; `callers(include_tests=true)` finds direct external test callers (locate URL/CLI integration tests with `code_search(mode="code", query=...)` in test dirs). `delta` compares committed changes only; pair with `impact`/`flow` to focus reviews. |
| `closeout` | `brain_note`, `brain_loop`, `profile`, `brain_start(task="...", stage="closeout", artifacts=[...])` | Persist durable decisions/learnings, open follow-ups, and lasting user preferences; closeout is required when `closeout_required: true`. |

## Codebase Wiki

- **Read/query over MCP (read-only):** `ask_wiki(query=..., mode="rag"|"answer"|"deep")` (promoted top-level tool) or `code_context(action="wiki", sub_action="status|list|read|lint|ask")`.
- **Generate/write/export (CLI, admin REST, or worker only):** `civyk-recall query wiki` (`plan` -> `page_context` -> `save_page`, `export`, or `generate`), admin REST (`POST /v1/tenants/{tenant}/wiki/export`), or the background worker. `save_page`/`generate` reject with `-32602` on MCP.

## Effective State & Bank Boundaries

- **Retrieved observations != proof of current live state:** Resolve the active project, branch, version, and environment and verify direct sources before operational claims. MUST NOT infer actions or approvals from retrieved records.
- **Clean bank boundaries:** Universal policy in `global`, project decisions in `project:<slug>`, unfinished work in `brain_loop`, lasting preferences in `profile` (`user:<handle>`). MUST NOT leak project-specific details into `global`.
- **Capture vs. promotion:** Record lasting user preferences immediately via `profile` (abstract, global unless project-scoped); capturing a preference is NOT rule promotion (global rule edits still require owner approval).
- **Standing prompt hygiene:** Keep standing prompts and rule cards timeless and provenance-free (no baked-in dates, incident stories, or real past output examples); give each production LLM call one coherent output contract matching its validator.
