# Development

Build, local run, and CI for this image. User-facing env-var setup and
volume mounts live in [README.md](README.md); for non-obvious script
internals see [AGENTS.md](AGENTS.md).

## Prerequisites

- Docker
- A reachable PostgreSQL instance (for local end-to-end testing)
- S3-compatible storage credentials (for upload testing)

## Build

```bash
docker build -t database-backup .
```

To target a different PostgreSQL client major:

```bash
docker build --build-arg POSTGRES_VERSION=16 -t database-backup .
```

## Run locally

The image is one-shot — `CMD` runs `backup.sh` and exits. To test end
to end against a real database + bucket:

```bash
cat > cron-env <<EOF
export BUCKET_NAME=my-backup-bucket
export DATABASE_HOST=db.example.com
export DATABASE_USER=postgres
export DATABASE_NAME=mydb
export PGPASSWORD=secret
export AWS_ENDPOINT_URL_S3=https://<namespace>.compat.objectstorage.<region>.oraclecloud.com
export AWS_ACCESS_KEY_ID=...
export AWS_SECRET_ACCESS_KEY=...
EOF

docker run --rm \
  -v "$PWD/cron-env:/opt/backup/env/cron-env:ro" \
  -v "$PWD/backups:/opt/backup/files" \
  database-backup
```

Add `-it --entrypoint bash` to get a shell instead of running the
script directly.

## Iterating on `backup.sh`

The script is small enough to iterate by editing on disk and
rebuilding, but you can also mount it over the baked-in copy:

```bash
docker run --rm \
  -v "$PWD/files/backup.sh:/opt/backup/backup.sh:ro" \
  -v "$PWD/cron-env:/opt/backup/env/cron-env:ro" \
  database-backup
```

## Linting

There's no test suite. `shellcheck` on the shell script is the
closest thing to lint:

```bash
shellcheck files/backup.sh
```

## CI / release

CI is GitHub Actions: three files in `.github/workflows/`, plus the fleet failure notifier. Shared logic comes
from `tnoff/github-workflows` (composite actions and reusable workflows), SHA-pinned in `uses:` and kept current
by Renovate.

- `ci.yml` runs on pull requests. The `CI result` job is the one the branch ruleset requires. Which jobs run
  depends on the files changed: the image build when the `Dockerfile`, `requirements.txt` or `files/` change;
  shellcheck when `files/*.sh` or `.github/` change; the workflow contracts check when `.github/` changes. The
  secret scan always runs, and `bump-version` writes the `VERSION` bump and changelog fragment on
  `renovate/dev-*` PRs. The path lists are in the `changes` job.
- `cd.yml` runs on pushes to `main`, and what runs depends on what the push changed. A push that changes
  `VERSION` is a release: one job folds the changelog fragments, tags, creates the GitHub release and asks
  fleet-mirror to mirror the repo (every push is mirrored). A push that changes `VERSION` and an image input builds and pushes
  the image to OCIR (`docker-push-oidc.yml`, logging in with the job's GitHub OIDC identity, no stored
  credential) and then dispatches `image-bump` to `docker-apps` (`trigger-bump-dispatch.yml`), which opens the
  pin-bump PR. The docs are published when `docs/`, `mkdocs.yml`, `catalog-info.yaml` or the root `README.md` (symlinked into `docs/`) changed.
- `scheduled.yml` runs weekly, and by hand from the Actions tab: Renovate and stale-branch pruning. A manual run
  does Renovate only, unless you tick branch cleanup.

`VERSION` at the repo root drives release tagging. Bump it, push to `main`, CD handles the tag.

## Where it runs

Two CronJobs in `tnoff/docker-apps` (`apps/discord/db-sqlite-backup-cronjob.yaml` and
`apps/hathor/db-sqlite-backup-cronjob.yaml`) own the schedule, sidecars and env.
Bumping the image is automatic via `trigger-bump-dispatch.yml`.
