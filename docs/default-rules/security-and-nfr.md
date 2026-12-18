---
id: global/rules/security-and-nfr
status: active
rev: 1
updated: 2026-12-18
scope: global
summary: "Secret custody, path safety, atomic persistence, rate-limit handling, and reversibility"
---
# Security and Non-Functional Standards

## Secrets and Sensitive Data

- NEVER store API keys, tokens, passwords, private keys, or sensitive personal data in source files, tests, logs, prompts, or memory records.
- Reference the environment variable or secret vault key name only, and redact secret values if they ever appear in tool output.

## Path, Boundary, and Write Safety

- Validate external inputs, identifiers, paths, and permissions at API and CLI boundaries.
- Before any destructive filesystem operation, inspect the real path metadata and refuse symlinks, junctions, reparse points, or path traversal outside the intended root.
- Write persistent config, state, and files atomically (temp file + rename) so interrupted writes never corrupt state.

## Reliability and Cost Hygiene

- Use bounded timeouts and sensible retries for network/subprocess calls.
- **Stop immediately on rate-limit, quota, or 429 errors** — never retry blindly into a usage limit; preserve progress and report cleanly.
- Take verified backups before risky schema migrations, bulk maintenance, or deployment rollouts, and keep a tested rollback path.
- Never bypass access controls, permission checks, CAPTCHAs, or sandbox boundaries.
