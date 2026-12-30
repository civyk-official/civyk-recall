---
id: global/rules/recall-workflow
status: active
rev: 4
updated: 2026-12-30
scope: global
summary: "Mandatory 9-stage protocol, Recall's 12 MCP tools (read-only code tools), and wiki workflows"
---
# Recall Workflow

## Mandatory Stage Protocol

1. **Start:** Call `brain_start(task="...", stage="read|plan|implement|verify|build|deploy|release|merge|closeout")` before acting.
2. **Paginate:** If `next_cursor != null`, fetch every remaining page (`cursor=...`) before acting — never skip rules.
3. **Escalate:** Re-call `brain_start` on every new task, peer handoff pickup, stage escalation (`plan` -> `implement` -> `build` -> `deploy`), and post-compaction resume.
4. **Closeout:** High-risk stages (`build`, `deploy`, `release`, `merge`) set `closeout_required: true`. Call `brain_start(stage="closeout", artifacts=[...])` before replying.
5. **Persist:** Save durable decisions/fixes with `brain_note` and open follow-ups with `brain_loop` before finishing. Use `profile` for lasting user preferences only (never secrets, identity data, procedures, or task progress).

*Examples:* Read-only Q&A -> `stage="read"`. Feature edit -> `stage="implement"`. Release deploy -> `stage="deploy"`, then `stage="closeout"` before replying.

## Recall Tools vs Built-in Tools (12 MCP Tools)

Pass `repo_root` or `repo_id` on indexed repos. All 5 `code_*` MCP tools are **strictly read-only**. When `RECALL_COORDINATION_ENABLED=true`, `/mcp` also exposes 1 compact 13th `coord` tool (solo default stays 12 tools, 0 token overhead):

| Need | Preferred tool | Built-in wins when |
|---|---|---|
| Symbols, definitions, files, AST, meaning | `code_search` (`symbols`, `definition`, `code`, `files`, `explore`, `semantic`) | Exact literal in a known file or env key |
| Detail, callers, references, hierarchy, similar, blast radius | `code_symbol` (`detail`, `callers`, `references`, `hierarchy`, `similar`, `impact`) | Exact count in one known file |
| Impacted tests | `code_tests` (`for_file`, `recommended`, `code_for_test`) | Running the test command itself |
| Architecture, task, delta, docs, trace, wiki (read-only) | `code_context` (`architecture`, `task`, `delta`, `docs`, `trace`, `wiki`) | Reading exact lines before editing |
| Index freshness | `code_status` (`check` only; reindex runs via CLI/daemon/admin REST) | Never — use `code_status` |

## Codebase Wiki

- **Read/query over MCP (read-only):** `code_context(action="wiki", sub_action="status|list|read|export|lint|ask")`.
- **Generate/write (CLI or worker only):** `civyk-recall query wiki` (`plan` -> `page_context` -> `save_page`, or `generate`) or the background worker. `save_page`/`generate` reject with `-32602` on MCP.

## Effective State & Bank Boundaries

- **Retrieved observations != proof of current live state:** Resolve the active project, branch, version, and environment and verify direct sources before operational claims. NEVER infer actions or approvals from retrieved records.
- **Clean bank boundaries:** Universal policy in `global`, project decisions in `project:<slug>`, unfinished work in `brain_loop`, lasting preferences in `profile` (`user:<handle>`). NEVER leak project-specific details into `global`.
- **Capture vs. promotion:** Record lasting user preferences immediately via `profile` (abstract, global unless project-scoped); capturing a preference is NOT rule promotion (global rule edits still require owner approval).
- **Standing prompt hygiene:** Keep standing prompts and rule cards timeless and provenance-free (no baked-in dates, incident stories, or real past output examples); give each production LLM call one coherent output contract matching its validator.
