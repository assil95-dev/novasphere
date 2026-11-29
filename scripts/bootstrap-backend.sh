#!/usr/bin/env bash
set -euo pipefail

REGION="us-east-1"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="novasphere-tfstate-${ACCOUNT_ID}"

# le lab interdit aws_s3_bucket en terraform
aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled
aws s3api put-bucket-encryption --bucket "$BUCKET" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

for env in dev prod; do
  sed -i.bak "s#bucket       = \".*\"#bucket       = \"${BUCKET}\"#" "envs/${env}/backend.tf"
  rm -f "envs/${env}/backend.tf.bak"
done
echo "Bucket de state : ${BUCKET} (backend.tf mis à jour, à commiter)"
