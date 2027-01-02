# Changelog

All notable changes to database-backup will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.5] - 2027-01-02

### Changed

- Bumped tnoff/s3-client to v0.6.2

## [0.2.4] - 2027-01-02

### Changed

- chore(deps): pin python docker tag to d774b04

## [0.2.3] - 2026-12-26

### Changed

- Bumped tnoff/s3-client to v0.6.1

## [0.2.2] - 2026-12-19

### Changed

- Bumped tnoff/s3-client to v0.6.0

## [0.2.1] - 2026-12-16

### Changed

- Bumped tnoff/s3-client to v0.5.2

## [0.2.0] - 2026-12-10

### Changed

- The upload now uses the s3-client package (`s3-client[oci]` v0.5.1) instead of `aws s3api put-object`, and `awscli` is gone from the image. With the S3 variables it works as before (`AWS_ENDPOINT_URL_S3`, the key or `AWS_SHARED_CREDENTIALS_FILE`, and a region; the two checksum settings are no longer needed). With `S3_BACKEND=oci` it uploads through Oracle Object Storage's native API with the pod's resource principal (`OCI_NAMESPACE`, `OCI_RESOURCE_PRINCIPAL_*`), so a CronJob no longer needs an `rclone` gateway sidecar. The object key is still the file name, and any failure still exits non-zero. `files/aws.sh` is replaced by `files/upload.py`.

## [0.1.4] - 2026-11-14

### Changed

- Bumped awscli to v1.46.3

## [0.1.3] - 2026-10-31

### Changed

- Bumped awscli to v1.46.2

## [0.1.2] - 2026-10-17

### Changed

- chore(deps): update python docker tag to v3.15

## [0.1.1] - 2026-10-07

### Changed

- Bumped awscli to v1.46.1

## [0.1.0] - 2026-10-02

### Changed

- Added DATABASE_TYPE=sqlite: backs up a SQLite file with the online-backup API, verifies the copy, and fails without uploading on any error

## [0.0.32] - 2026-08-08

### Changed

- Bumped awscli to v1.46.0

## [0.0.31] - 2026-08-01

### Changed

- Bumped awscli to v1.45.62

## [0.0.30] - 2026-07-25

### Changed

- Bumped awscli to v1.45.56

## [0.0.29] - 2026-07-19

### Changed

- Bumped awscli to v1.45.51

## [0.0.28] - 2026-07-11

### Changed

- Bumped awscli to v1.45.46

## [0.0.27] - 2026-07-04

### Changed

- Bumped awscli to v1.45.40

## [0.0.26] - 2026-06-28

### Changed

- Bumped awscli to v1.45.36

## [0.0.25] - 2026-06-14

### Changed

- Bumped awscli to v1.45.29

## [0.0.24] - 2026-06-06

### Changed

- Bumped awscli to v1.45.24

## [0.0.23] - 2026-06-04

### Changed

- Bumped awscli to v1.45.22

## [0.0.22] - 2026-06-03

### Changed

- Bumped awscli to v1.45.20

## [0.0.21] - 2026-06-02

### Changed

- Bumped awscli to v1.45.19

## [0.0.20] - 2026-05-30

### Changed

- Bumped awscli to v1.45.18

## [0.0.19] - 2026-05-28

### Changed

- Bumped awscli to v1.45.16

## [0.0.18] - 2026-05-27

### Changed

- Bumped awscli to v1.45.15

## [0.0.17] - 2026-05-23

### Changed

- Bumped awscli to v1.45.14

## [0.0.16] - 2026-05-22

### Changed

- Bumped awscli to v1.45.13

## [0.0.15] - 2026-05-21

### Changed

- Bumped awscli to v1.45.12

## [0.0.14] - 2026-05-20

### Changed

- Bumped awscli to v1.45.11

## [0.0.13] - 2026-05-19

### Changed

- Bumped awscli to v1.45.10

## [0.0.12] - 2026-05-16

### Changed

- Bumped awscli to v1.45.9

## [0.0.11] - 2026-05-15

### Changed

- Bumped awscli to v1.45.8

## [0.0.10] - 2026-05-14

### Changed

- Bumped awscli to v1.45.7

## [0.0.9] - 2026-05-10

### Added
- GitLab Release is now published automatically on each new tag, with release notes pulled from the matching CHANGELOG section
- Renovate MRs now bump CHANGELOG.md alongside VERSION via the shared bump-version template's BUMP_CHANGELOG option

### Changed
- Source tarballs attached to GitLab Releases now contain only the Dockerfile, runtime scripts, and install metadata (`LICENSE`, `VERSION`, `requirements.txt`, `files/`); CI configs, top-level docs, and bot configuration are excluded via `.gitattributes`
- Removed the `stage: validate` override on `bump-version` — the shared template now pins `stage: .pre` itself
