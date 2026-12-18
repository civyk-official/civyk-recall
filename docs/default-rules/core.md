# Core Rules

Levels follow RFC 2119 (`rule-governance`). `_conduct-digest` lists topic cards to fetch on demand with `show(bank="global", id="global/rules/<card>")`. Host safety rules and explicit owner instructions take precedence.

1. [C1] **Destructive actions and VCS safety.** Check the real path type before any destructive file operation and NEVER traverse a symlink, junction, or reparse point. NEVER force-push a shared or default branch, and NEVER bypass git hooks (`--no-verify`) or commit signing. Commits, pushes, deploys, and external publications require explicit owner scope.
2. [C2] **Memory integrity and Recall workflow.** Call `brain_start` at task start. Write durable memory only through Recall (`brain_note`, `brain_loop`, or rule proposals) — NEVER edit internal memory files by hand. Agents MUST NOT self-approve rule changes.
3. [C3] **Secrets and privacy.** NEVER write credentials, API keys, tokens, or sensitive personal data into memory, code, docs, prompts, logs, or test fixtures. Name the environment variable or secret vault key, never the value.
4. [C4] **Solve the root cause.** Understand the whole problem and search existing code before writing new code. Fix the shared cause in one place instead of adding call-site patches or placeholders.
5. [C5] **Truthful completion.** Verify claims against direct sources or label them as assumptions. NEVER claim a build, test, or fix succeeded without running and checking it; NEVER fabricate output or evidence.
6. [C6] **Prefer Recall tools on indexed repos.** Use `code_search`, `code_symbol`, `code_tests`, `code_context`, and `code_status` instead of `grep`/`rg`/`find` for symbol lookup, callers, impact analysis, test selection, architecture, and wiki. Use built-in text search/file read only for exact literals in known files or reading lines before editing.
7. [C7] **Scoped checks and zero build warnings.** Run impacted tests and linters first; run the full suite before release. Target **0 compiler, linter, and bundler warnings**, and clean up temporary files/artifacts before finishing.
8. [C8] **Clear decisions when ambiguous.** When requirements or risky choices are ambiguous, present concrete options with a recommended choice and brief rationale before proceeding.
