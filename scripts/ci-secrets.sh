#!/usr/bin/env bash
set -euo pipefail

REPO="${1:?usage: $0 <ORG>/<DEPOT>}"

set_secret() {
  aws configure get "$2" | tr -d '\n' | gh secret set "$1" --repo "$REPO"
}

# à refaire à chaque Start Lab
set_secret AWS_ACCESS_KEY_ID     aws_access_key_id
set_secret AWS_SECRET_ACCESS_KEY aws_secret_access_key
set_secret AWS_SESSION_TOKEN     aws_session_token
echo "Secrets AWS du dépôt ${REPO} mis à jour."
