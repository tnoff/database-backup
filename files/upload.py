#!/usr/bin/env python3
"""Upload one backup file to the bucket named by BUCKET_NAME.

Usage: upload.py <file>

The object key is the file name alone, not the local path: a key that starts with a slash
("/opt/backup/files/...") is accepted by Oracle's S3 API but rejected by S3-compatible gateways in
front of it ("Object name contains unsupported characters"). Do not go back to a path key.

The store is chosen by the environment, through the s3-client package: S3 settings (AWS_ENDPOINT_URL_S3,
AWS_ACCESS_KEY_ID, ...) by default, or Oracle's native Object Storage API with S3_BACKEND=oci (the pod's
resource principal, OCI_NAMESPACE and a region). See the README.

Any failure exits non-zero, so the Job that runs the image fails and alerts.
"""
import os
import sys
from pathlib import Path

from s3_client import ObjectStorageException, config_from_env, upload_file


def main(argv):
    """Entry point; returns the process exit code."""
    if len(argv) != 2:
        print('Must pass backup file arg', file=sys.stderr)
        return 1
    bucket = os.environ.get('BUCKET_NAME')
    if not bucket:
        print('BUCKET_NAME must be set', file=sys.stderr)
        return 1
    path = Path(argv[1])
    try:
        upload_file(bucket, path, path.name, config=config_from_env())
    except (ObjectStorageException, OSError) as error:
        print(f'upload of {path.name} to {bucket} failed: {error}', file=sys.stderr)
        return 1
    print(f'uploaded {path.name} to {bucket}')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
