---
id: global/rules/security-and-nfr
status: active
rev: 2
updated: 2026-12-25
scope: global
summary: "Secret custody & screening, path safety, atomic writes, rate-limit hard-stop, and rollback"
---
# Security & Non-Functional Standards

## Secrets & Screening

- NEVER store keys, tokens, passwords, or personal data in source, tests, logs, prompts, or memory. Name the env var or vault key only; redact leaked values immediately.
- Screen outbound text before calling external LLMs/rerankers and preserve write-time secret screening on exported or indexed records.

## Path, Boundary & Persistence Safety

- Validate external inputs, identifiers, paths, and permissions at API/CLI boundaries.
- Check real path metadata before destructive filesystem ops; refuse symlinks, junctions, reparse points, and traversal outside the target root.
- Write config, state, and receipts atomically with owner-only permissions (`private_io` / temp + rename).

## Reliability, Cost & Rollback

- Bound network/subprocess calls with explicit timeouts and safe retries.
- **Stop immediately on rate-limit, quota, or 429 errors** — preserve progress and report cleanly.
- Take verified backups before risky migrations/maintenance and keep 1 tested rollback. NEVER bypass access controls, CAPTCHAs, or sandbox boundaries.
