# AGENTS.md

Guidance for AI coding agents working in this repository. For end-user
docs (env vars, S3 setup, volumes) see [README.md](README.md); for
build, local run, and CI see [DEVELOPMENT.md](DEVELOPMENT.md).

## What this image does

One-shot `pg_dump | gzip | upload.py` runner (or, with
`DATABASE_TYPE=sqlite`, `sqlite_backup.py | gzip | upload.py`). The container
is not meant to be long-running — the CronJob in `tnoff/docker-apps`
(`apps/discord/db-sqlite-backup-cronjob.yaml`) runs it to completion. No in-container
cron daemon despite the file name (`cron-env`).

Shape:

```
.
├── Dockerfile          # python:3.15-slim-bookworm + postgres client + s3-client
├── files/
│   ├── backup.sh       # entrypoint — invoked by `CMD` in the Dockerfile
│   ├── sqlite_backup.py # online copy + verification for DATABASE_TYPE=sqlite
│   └── upload.py       # uploads one file with the s3-client package (S3 or S3_BACKEND=oci)
├── requirements.txt    # s3-client[oci] pin (only Python dep)
└── VERSION             # source of truth for release tagging
```

## Non-obvious internals

### `cron-env` file is sourced at runtime, not built in

`backup.sh` checks for `/opt/backup/env/cron-env` and `source`s it if
present. That file is intentionally **not** baked into the image —
it's mounted from outside (a Kubernetes Secret, a docker volume, etc.)
so credentials never live in the image layer. If the file isn't
mounted, `pg_dump` still runs but will fail without `PGPASSWORD` /
`DATABASE_*` set in the container's env.

### `upload.py` uses the file name as the object key

`upload.py` uploads with `path.name` as the key, so objects
land at `<timestamp>.sql.gz` in the bucket. Until 0.1.3 the key was the full local path
(`/opt/backup/files/<timestamp>.sql.gz`, with a leading slash); that is accepted by
Oracle's S3 API but rejected by S3-compatible gateways in front of it, so don't go back
to a path key.
TLS is verified normally; don't add a way to switch that off.

### The store is chosen by the environment, not the code

`upload.py` calls `config_from_env()`: the AWS_* variables give an S3 config, and `S3_BACKEND=oci` gives Oracle's
native API with the pod's resource principal (the `[oci]` extra supplies `cryptography` for signing). Keep the
script free of store-specific code so a CronJob switches stores with env alone. The OCI backend uploads in one
request (no multipart), which is fine for these backups, well under the service's per-object limit.

### `PGDUMP_ARGS` and `GZIP_ARGS` are arrays, not strings

```bash
PGDUMP_ARGS=(${PGDUMP_ARGS:-})
GZIP_ARGS=(${GZIP_ARGS:-})
```

The env var is read as a single string and split on IFS, so values
with embedded spaces (e.g. `--exclude-table=public.foo bar`) will be
split unexpectedly. If a downstream config needs that, switch to
`mapfile` or pass JSON and parse with `jq`.

### Working directory is wiped after each run

`backup.sh` ends with `find "$BACKUP_DIR" -type f -delete`. The
gzipped dump is uploaded then removed. If the upload fails, the file
is deleted anyway — there is **no local retention**. Don't rely on
the volume mount as a backup-of-the-backup; treat S3 as the only
record.

### Postgres major is a build arg

`ARG POSTGRES_VERSION=17` in the Dockerfile sets the default. To bump the
bundled client, edit the ARG default; CI rebuilds and docker-apps picks up the
new pin through the `image-bump` dispatch.

### `set -ux` (no `e`)

`backup.sh` runs under `set -ux` but **not** `-e`. That's deliberate:
if `pg_dump` fails, the script still attempts the (now empty) upload
so the failure surfaces as an empty file in the bucket rather than a
silent missing job. Don't add `-e` — it would short-
circuit error reporting.

The sqlite path is the exception and is deliberately stricter: it checks each
step and exits non-zero without uploading on any failure. Do not copy the
postgres "upload whatever we have" behaviour into it, and do not loosen it: a
backup of a database nobody can regenerate must never be a silently empty
object.

### Backup file naming

```
$BACKUP_DIR/$(date -u '+%Y-%m-%d-%H-%M-%S').sql.gz
```

UTC timestamp to the second. Two runs in the same second would
collide; nothing in this image guards against it because the CronJob
schedule never schedules sub-second.

## Conventions

- New env vars need a row in [README.md](README.md#environment-variables).
- New optional CLI args follow the `<UPPER>_ARGS` pattern read as an
  array (see PGDUMP_ARGS).
- The image stays one-shot — no in-container scheduling, no daemons.
