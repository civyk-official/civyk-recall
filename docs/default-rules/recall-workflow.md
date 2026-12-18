---
id: global/rules/recall-workflow
status: active
rev: 1
updated: 2026-12-18
scope: global
summary: "How to drive Recall's 12 MCP tools for memory, code intelligence, wikis, and session closeout"
---
# Recall Workflow

## Session Lifecycle

1. **Start (`brain_start`)**: Call `brain_start` first on every task to load active rules, recent context, and bank routing.
2. **Lookup (`search`, `show`, `sessions`, `profile`)**:
   - Use `search` + `show` for prior decisions, learnings, and rules (`global/rules/*`).
   - Use `sessions` for past cross-provider agent transcripts.
   - Use `profile` for lasting user preferences only (never store secrets, identity records, procedures, or task progress there).
3. **Closeout (`brain_note`, `brain_loop`)**:
   - Record durable decisions, verified fixes, and learnings with `brain_note` before finishing substantive work.
   - Track unfinished work, open follow-ups, or blocked items with `brain_loop`.

## Recall Code Tools vs Built-in Tools

On indexed repositories (always pass `repo_root` or `repo_id`):

| Need | Preferred tool | Built-in `grep`/`rg`/`read_file` wins when |
|---|---|---|
| Find symbols, definitions, files, AST matches, or concepts | `code_search` (`symbols`, `definition`, `code`, `files`, `explore`, `semantic`) | Exact literal string in a known file or config/env key |
| Inspect symbol detail, callers, references, hierarchy, duplicates, or blast radius | `code_symbol` (`detail`, `callers`, `references`, `hierarchy`, `similar`, `impact`) | Exact occurrence count in a single known file |
| Find affected tests before editing or committing | `code_tests` (`for_file`, `recommended`, `code_for_test`) | Running the test command itself |
| Read subsystem context, architecture, branch delta, docs, or stack trace mapping | `code_context` (`architecture`, `task`, `delta`, `docs`, `trace`, `wiki`) | Reading exact lines of a known file verbatim before editing |
| Check index freshness or trigger reindex | `code_status` (`check`, `reindex`) | Never — use `code_status` |

## Codebase Wiki Authoring

Use `code_context(action="wiki", sub_action=...)` (or `civyk-recall query wiki`):
- Read & check health: `status`, `list`, `read`, `export`, `lint`, `ask`.
- Bootstrap or refresh `memory/deep-wiki/<branch>/`: `plan` -> `page_context(page_id=...)` -> write grounded Markdown with `[path:Lstart-Lend]` citations -> `save_page`. Use `generate` for fast deterministic outlines.
