---
name: Evaluation report
about: Tell us how setting up and using civyk-recall went
title: "Evaluation: <your setup in a few words>"
labels: evaluation
---

<!--
Do not paste keys, session tokens, .env contents or admin.key. Replace host, machine and repository names you want to keep private.
-->

## Version and licence use

- civyk-recall version (output of `civyk-recall --version`):
- Image tag (`RECALL_TAG`, for example `v0.4.0`):
- Use: personal / commercial evaluation (commercial use needs a licence; see the Licence section of the README)

## Setup time

- Total minutes from start to a first successful `search` or `brain start`:
- Minutes per part (server, Windows client, sign-in, agent wiring):
- If you tried coordination: minutes from turning it on to two agents listed by `civyk-recall coord sessions`:
- Where did you wait (image pull, migrations, downloads)?
- Which step in docs/install.md or docs/coordination.md was unclear, missing or wrong?

## Environment

- Server host OS and Docker version (`docker compose version`):
- Developer machine (Windows version):
- Server and client on the same machine? yes / no
- HTTPS for other machines set up? yes / no

## Agents used

- [ ] Claude Code
- [ ] Codex CLI
- [ ] Antigravity
- [ ] Cursor
- [ ] Other (as listed by `civyk-recall init --list`):
- Wired with: stdio entry (default) / `--http`
- Number of machines and people:

## Memory and code

- Did an agent find something another agent or session had written? yes / no / not tried
- Did you index a repository? Languages and rough size:
- Did a code tool answer correctly? Examples of right and wrong answers:

## Coordination (enabled by default since `v0.7.6`)

- Did you keep it enabled (`RECALL_COORDINATION_ENABLED=true` default, hooks auto-enabled when signed in), opt into fail-closed gates (`civyk-recall coord enforce on`), or disable it (`civyk-recall coord enforce off`)? yes / no, and why:
- For Codex: did you trust the hooks with `/hooks`? Did `civyk-recall coord enforce status` show them as trusted?
- Did each agent see the others in `civyk-recall coord sessions`? yes / no
- Was a file edit under another session's lease refused? yes / no / not tried
- Did messages arrive (`coord msg inbox`, `coord watch`)? yes / no / not tried
- Did you use the push, deploy or migration check (`civyk-recall rule-check ask`)? What happened?
- Did you use the Health page Coordination panel or an Inbox conflict decision?
- Anything that surprised you (a session gone stale, a lease left behind, a refusal you did not expect):

## What worked

(Say what you did and what you saw.)

## What failed or was confusing

- What you ran (commands, with secrets removed):
- What you expected:
- What happened (error text, exit code):
- Output of `civyk-recall agent status`, `civyk-recall coord status` and `/readyz` if relevant:

## Would you keep using it?

yes / maybe / no, and why:

## Anything else
