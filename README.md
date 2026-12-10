# Database Backup

Runs a one-shot backup, gzips it and uploads the result to S3-compatible
object storage (OCI Object Storage in this fleet). Not a service: the container
runs once and exits. The default is `pg_dump`; `DATABASE_TYPE=sqlite` backs up a
SQLite file instead (see [SQLite](#sqlite)).

## PG Version

The image ships `postgresql-client-17` by default. Override at build
time with `--build-arg POSTGRES_VERSION=<n>` if you need a different
major (e.g. when targeting an older database server).

## Volumes

Dumps are written to `/opt/backup/files` and deleted at the end of every run
(whether or not the upload succeeded), so S3 is the only record. The upload key
is the file name, `<UTC timestamp>.sql.gz` (postgres) or `<UTC timestamp>.sqlite.gz`
(sqlite). Before version 0.1.3 it was the full local path with a leading slash
(`/opt/backup/files/<UTC timestamp>...`); objects written then keep that key until they
expire.

Optionally mount a `cron-env` file at `/opt/backup/env/cron-env`; it is sourced
if present. Plain container environment variables work equally well.

## Environment Variables

Set these in the container environment, or as `export` lines in
`/opt/backup/env/cron-env`.

Requires:

- `BUCKET_NAME` - bucket in object storage
- `DATABASE_USER` - database user to connect with
- `DATABASE_HOST` - database host to connect to
- `DATABASE_NAME` - name of database
- `PGPASSWORD` - database password


## SQLite

Set `DATABASE_TYPE=sqlite` and `SQLITE_PATH=<path to the live database file>`;
the `DATABASE_HOST`, `DATABASE_USER`, `DATABASE_NAME` and `PGPASSWORD` variables
are not used. The container must be able to read that file. On a
ReadWriteOnce volume that is a per-**node** limit, not per-pod, so a Job can
mount the live database's volume if it is scheduled onto the same node: use a
required `podAffinity` on the database pod's labels with
`topologyKey: kubernetes.io/hostname`, run it as the database's uid/gid, and
give it an `emptyDir` at `/opt/backup/files` (the image's working directory is
root-owned, so a non-root user cannot create it). A CronJob is preferred to a
sidecar in the database pod: a failing sidecar marks the whole pod NotReady and
takes the database out of its Service, where a failed Job only fails. See
`apps/discord/db-sqlite-backup-cronjob.yaml` in `tnoff/docker-apps` for the
working example.

The copy is taken with SQLite's online-backup API, so it is consistent while the
database is being written (WAL included), and it is written as one
self-contained file with no `-wal` or `-shm` to ship. The source is opened
read-only, so a wrong path is an error rather than a new empty database. The copy
is integrity-checked, and a database with no tables is refused.

Unlike the postgres path, any failure (missing file, failed check, failed
upload) exits non-zero and uploads nothing, so a wrapping loop or Job sees it.

To restore, stop the database process, `gunzip` the object to the database path,
delete any stale `-wal` and `-shm` files beside it, and start the process.

## Object storage setup

The upload goes through the [s3-client](https://github.com/tnoff/s3-client) package, and the
environment picks the store. `BUCKET_NAME` names the bucket in both cases.

**S3-compatible endpoint** (the default). The standard AWS variables:

- `AWS_ENDPOINT_URL_S3`
- `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY`, or `AWS_SHARED_CREDENTIALS_FILE`
- `AWS_REGION` or `AWS_DEFAULT_REGION`

Any S3-compatible endpoint with a real key works. The checksum settings
(`AWS_REQUEST_CHECKSUM_CALCULATION` and `AWS_RESPONSE_CHECKSUM_VALIDATION`) that `aws s3api` needed against OCI's
S3 endpoint are not read by this client and can be dropped.

**Oracle's native Object Storage API** (`S3_BACKEND=oci`). For a pod that holds a federated resource
principal (tnoff/terraform#217) and so has no key for OCI's S3 endpoint. The `rpst` sidecar writes the
principal's token and key, and the image reads them straight from there, so no `s3-gateway` sidecar is needed:

- `S3_BACKEND=oci`
- `OCI_NAMESPACE`: the tenancy's Object Storage namespace
- `OCI_RESOURCE_PRINCIPAL_REGION` (or `OCI_REGION`)
- `OCI_RESOURCE_PRINCIPAL_RPST` and `OCI_RESOURCE_PRINCIPAL_PRIVATE_PEM`: the files the `rpst` sidecar writes

An API key works as well (`OCI_CLI_TENANCY`, `OCI_CLI_USER`, `OCI_CLI_FINGERPRINT`, `OCI_CLI_KEY_FILE`). The
full list is in the s3-client README. `PGSSLMODE=require` is set for the database connection in the `pg_dump`
mode.

## Optional Args

`PGDUMP_ARGS` adds args to the `pg_dump` command; `GZIP_ARGS` adds args to
`gzip`. Both are split on whitespace.

## Consumers

The image is `iad.ocir.io/tnoff/database_backup`. In `tnoff/docker-apps` two
CronJobs run it, both with `DATABASE_TYPE=sqlite`:

- `discord-db-sqlite-backup` (`apps/discord/db-sqlite-backup-cronjob.yaml`, 11:30 UTC). Its catalog
  Component is `discord-database-backup`, declared in `tnoff/docker-apps` next to the manifest (the
  name predates the move off Postgres and was kept so existing `dependsOn` edges resolve).
- `hathor-db-sqlite-backup` (`apps/hathor/db-sqlite-backup-cronjob.yaml`, 04:40 UTC), catalog Component
  `hathor-database-backup`.

Each is configured entirely through env and writes to its own bucket with a federated resource
principal from the `rpst` sidecar (see Object storage setup). Image pins are bumped automatically via the `image-bump` dispatch on release. See
`techdocs/docker-apps` there (database backups) for the cross-repo picture. The `pg_dump` mode
remains and is the default, but nothing currently uses it: the earlier Postgres consumers (the
Postgres CronJob for the discord database, and `backstage-database-backup` for the backstage
catalog) were retired when both databases moved to SQLite.

## For developers

- [DEVELOPMENT.md](https://github.com/tnoff/database-backup/blob/main/docs/DEVELOPMENT.md) — build, local run, CI.
- [AGENTS.md](https://github.com/tnoff/database-backup/blob/main/docs/AGENTS.md) — non-obvious internals for AI coding agents.