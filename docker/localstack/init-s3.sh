#!/usr/bin/env bash
# LocalStack ready hook: creates the local media bucket (spec 15.1, TR-MED-02).
# Runs inside the localstack container from /etc/localstack/init/ready.d/.
# No CORS config: the Android app is not a browser, so CORS does not apply (spec 12.8).
set -euo pipefail

BUCKET="${MEDIA_BUCKET:-app-media-local}"
RELEASES_BUCKET="${RELEASES_BUCKET:-bolui-releases}"
REGION="${AWS_DEFAULT_REGION:-ap-southeast-5}"

ensure_bucket() {
  if awslocal s3api head-bucket --bucket "$1" >/dev/null 2>&1; then
    echo "[init-s3] bucket $1 already exists"
  else
    awslocal s3api create-bucket --bucket "$1" --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION"
    echo "[init-s3] created bucket $1"
  fi
}

# Releases bucket first: the healthcheck waits on the media bucket, so both exist once healthy.
# Local self-updater manifest (apps/mobile/env/local.json): http://10.0.2.2:4566/bolui-releases/android/latest.json
ensure_bucket "$RELEASES_BUCKET"
awslocal s3api put-bucket-policy --bucket "$RELEASES_BUCKET" --policy "{
  \"Version\": \"2012-10-17\",
  \"Statement\": [{\"Sid\": \"PublicReadAndroidOnly\", \"Effect\": \"Allow\", \"Principal\": \"*\",
    \"Action\": \"s3:GetObject\", \"Resource\": \"arn:aws:s3:::$RELEASES_BUCKET/android/*\"}]
}" || echo "[init-s3] releases policy not applied (non-fatal)"

ensure_bucket "$BUCKET"

# Same lifecycle idea as AWS (TR-MED-02): orphan uploads under posts/ expire after 1 day.
awslocal s3api put-bucket-lifecycle-configuration --bucket "$BUCKET" --lifecycle-configuration '{
  "Rules": [{
    "ID": "expire-orphan-post-photos",
    "Status": "Enabled",
    "Filter": {"And": {"Prefix": "posts/", "Tags": [{"Key": "orphan", "Value": "true"}]}},
    "Expiration": {"Days": 1}
  }]
}' || echo "[init-s3] lifecycle config not applied (non-fatal)"

echo "[init-s3] done"
