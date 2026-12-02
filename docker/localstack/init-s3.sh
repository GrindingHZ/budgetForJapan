#!/usr/bin/env bash
# LocalStack ready hook: creates the local photo bucket.
set -euo pipefail
awslocal s3api head-bucket --bucket app-media-local >/dev/null 2>&1 ||
  awslocal s3api create-bucket --bucket app-media-local --region ap-southeast-1 \
    --create-bucket-configuration LocationConstraint=ap-southeast-1
