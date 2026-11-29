#!/usr/bin/env bash
set -euo pipefail

REPO="${1:?usage: $0 <ORG>/<DEPOT>}"

for env in dev prod; do
  gh api -X PUT "repos/${REPO}/environments/${env}" > /dev/null
  openssl rand -base64 32 | tr -d '\n' | gh secret set APP_SECRET --env "$env" --repo "$REPO"
  echo "APP_SECRET généré pour l'environnement ${env}."
done
echo "Reste à faire à la main : Settings > Environments > prod > Required reviewers."
