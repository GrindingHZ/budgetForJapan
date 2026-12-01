#!/usr/bin/env bash
# LocalStack ready hook: creates the media and releases buckets.
set -euo pipefail

REGION="${AWS_DEFAULT_REGION:-ap-southeast-5}"

ensure_bucket() {
  awslocal s3api head-bucket --bucket "$1" >/dev/null 2>&1 ||
    awslocal s3api create-bucket --bucket "$1" --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION"
}

# The releases bucket is created first because the healthcheck waits on the media bucket.
ensure_bucket bolui-releases
awslocal s3api put-bucket-policy --bucket bolui-releases --policy '{
  "Version": "2012-10-17",
  "Statement": [{"Effect": "Allow", "Principal": "*", "Action": "s3:GetObject",
    "Resource": "arn:aws:s3:::bolui-releases/android/*"}]
}'

ensure_bucket app-media-local
# Uploads tagged orphan=true (never attached to a post) expire after a day, as on AWS.
awslocal s3api put-bucket-lifecycle-configuration --bucket app-media-local --lifecycle-configuration '{
  "Rules": [{
    "ID": "expire-orphan-post-photos",
    "Status": "Enabled",
    "Filter": {"And": {"Prefix": "posts/", "Tags": [{"Key": "orphan", "Value": "true"}]}},
    "Expiration": {"Days": 1}
  }]
}'
