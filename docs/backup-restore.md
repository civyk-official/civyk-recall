# Backup and restore

civyk-recall keeps two kinds of data, and each is protected differently:

| Data | Source of truth | Protected by |
| --- | --- | --- |
| Governed banks (bound to a git repository) | git | git itself: rebuild the rows from it |
| User banks and profiles, session history, scratch and harness banks, the spend ledger, the audit log, jobs | Postgres | the database dumps |
| Code banks | your working trees | re-upload: the daemons upload again on their next index pass |

## Scheduled backups

The `jobs` service, on by default, runs the ops schedule to dump the whole database every day into the `backups` volume as
`civyk-recall-<UTC stamp>.dump` (a `pg_dump` custom-format file). No OS scheduler is involved.

- After a success it keeps at most `RECALL_BACKUP_KEEP` scheduled dumps (default 7), and deletes
  those older than `RECALL_BACKUP_MAX_AGE_DAYS` (default 30). The newest always stays. A file you
  wrote with `backup --out` is never pruned.
- A failed run is retried after an hour. Failures show in `/readyz` as `backup_failing`, and no
  success within two periods as `backup_stale`.
- Several processes take one backup per period between them.

**Copy the dumps off the host.** The `backups` volume is on the same disk as the database, so it
covers a lost or corrupted database, not a lost host. List and copy them:

```sh
docker compose exec jobs ls /var/lib/civyk-recall/backups
docker compose cp jobs:/var/lib/civyk-recall/backups/<file> .
```

Run the copy from another machine that holds the same compose folder, with
`DOCKER_HOST=ssh://<docker host>`, and the copy lands off the host. Encrypt dumps you store
elsewhere: they hold your memory, sessions and audit log.

Keep `.env` (the database password and the key pepper) in a password manager or another secret
store as well. Without the pepper, every API key must be issued again.

## Manual backup

```sh
docker compose exec server civyk-recall-server backup --out /var/lib/civyk-recall/backups/civyk-recall.dump
docker compose cp server:/var/lib/civyk-recall/backups/civyk-recall.dump ./civyk-recall.dump
```

Each `pg_dump` run is bounded by `RECALL_PG_TIMEOUT_SECS` (default 3600 s). The password is passed
through the environment, never on the command line.

## Restore

Restore runs in one transaction: it either completes or changes nothing.

```sh
# copy the dump in, stop every service that uses the database, restore, start them again
docker compose cp ./civyk-recall.dump server:/var/lib/civyk-recall/backups/civyk-recall.dump
docker compose stop server jobs              # and worker, when that profile runs
docker compose run --rm server restore --in /var/lib/civyk-recall/backups/civyk-recall.dump --clean
docker compose start server jobs             # and worker
```

- Stop `jobs` and `worker` as well as `server`: each holds database connections, and
  `--clean` drops and recreates the tables they use.
- `--clean` drops only the objects the dump holds, so it restores a dump of the same schema.
  Without `--clean` the target database must be empty.
- To restore into a newer schema (a rollback), empty the database first; see
  [Operations: rollback](operations.md#downgrade-or-rollback).
- `pg_dump` and `pg_restore` in the server image are version 16, matching the database.

## Restore on a new host

1. Install Docker, put `docker-compose.yml` and your saved `.env` in a folder.
2. Start only the database: `docker compose up -d postgres`.
3. Restore the newest dump into the empty database before the server starts:
   `docker compose run --rm -v "$PWD:/in:ro" server restore --in /in/<file>.dump`.
4. Put the governed banks' deploy key back ([below](#push-credentials-for-governed-banks)).
5. Start the stack with `docker compose up -d` and check `/readyz`.
6. Rebuild each governed bank from git if its rows may be older than its repository:
   `docker compose exec server civyk-recall-server mirror rebuild --bank <bank>`.

## Rebuild governed banks from git

If the database is lost, or a governed bank's rows no longer match its repository (for example
after a history rewrite of the branch), rebuild them. Git is canonical, so nothing is lost:

```sh
docker compose exec server civyk-recall-server mirror rebuild --bank project:atlas
```

It drops the bank's rows and reloads them from the repository in one transaction, and prints a
sync report. For new commits, a plain `mirror pull` is enough.

## Push credentials for governed banks

The server commits and pushes governed-bank writes over SSH with a deploy key that lives only in
the `mirror-credentials` volume: never in `.env`, the database or a log.

1. Make the key on a trusted machine, outside every repository:
   `ssh-keygen -t ed25519 -N "" -C civyk-recall-server -f mirror_deploy_key`.
2. Add `mirror_deploy_key.pub` to the repository as a deploy key with write access.
3. Record the host key: `ssh-keyscan -t ed25519 github.com > known_hosts`, and compare its
   fingerprint (`ssh-keygen -lf known_hosts`) with the one your git host publishes.
4. Copy both into the volume, owned by the server user (uid 10001), the key with mode 0600:

   ```sh
   docker run --rm -v civyk-recall_mirror-credentials:/c -v "$PWD:/in:ro" debian:bookworm-slim \
     sh -c 'install -m 0600 -o 10001 -g 10001 /in/mirror_deploy_key /c/deploy_key &&
            install -m 0644 -o 10001 -g 10001 /in/known_hosts /c/known_hosts'
   ```

   Then delete the local private key, or keep it only in a password manager.
5. Bind the bank with its SSH URL: `civyk-recall-server mirror add --bank <bank> --repo git@<host>:<owner>/<repo>.git`.

Both files are read on every fetch and push, so a replaced key works on the next write without a
restart. When a push fails, nothing is recorded: the write answers `503 push_failed`, the agent's
spool keeps it, and `/readyz` reports `mirror_push_failing` until a push succeeds.

**Rotate the key** yearly, or at once on a suspected leak: add the new key as a second deploy key,
install it over the old file in the volume, make one write and check it answers with a commit, then
delete the old deploy key. On a leak, delete the old deploy key first: writes are spooled until the
new key is in place, and nothing is lost.

## What no backup includes

| Volume | Holds | If it is lost |
| --- | --- | --- |
| `data` | mirror clones and the embedding model | rebuilt from git and downloaded again |
| `providers` | the provider CLIs' sign-ins | sign the providers in again |
| `mirror-credentials` | the deploy key | install a new key |
| `caddy-data` | the LAN proxy's CA root and key | every client trusts the new root again |
