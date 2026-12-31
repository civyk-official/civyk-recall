# civyk-recall documentation

| Page | What it covers |
| --- | --- |
| [Install](install.md) | Requirements, starting the server with Docker Compose, verifying the images, installing the Windows client, signing in, wiring agents, LAN HTTPS, uninstall |
| [How it works](how-it-works.md) | Containers, banks and read sets, where data lives, search channels, write defense, the code index, how agents connect |
| [Cross-agent coordination](coordination.md) | What coordination gives agents, on-by-default server & 3-state client hooks, peer-challenge findings, limits, and walkthrough |
| [Commands](commands.md) | `civyk-recall` (including `coord`, `hook coord` and `rule-check`), `civyk-recall-daemon`, `civyk-recall-server` and `civyk-recall-models` |
| [MCP tools](mcp-tools.md) | The unified 13-tool core `civyk-recall` MCP server (incl. `ask_wiki`, plus conditional 14th `coord`): memory, wiki, `code_*`, arguments, protocol versions |
| [Configuration](configuration.md) | Every setting of the server, `jobs` and `worker` services, and the client |
| [Operations](operations.md) | Health, metrics, logs, hardening, upgrade, rollback and the incident runbook |
| [Backup and restore](backup-restore.md) | Scheduled and manual backups, restore, rebuild from git, key rotation |
| [Security](security.md) | Keys and roles, what leaves your machine, paid calls, verification, reporting a vulnerability |
| [Benchmarks](benchmarks.md) | Measured retrieval quality, latency, recovery and write-defense results, with method and dates |

The deployment files are in [`deploy/`](../deploy/): `docker-compose.yml`, `.env.example` and the
optional TLS overlay `docker-compose.tls.yml` with `tls/Caddyfile`.
