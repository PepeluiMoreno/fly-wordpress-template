#!/usr/bin/env bash
set -euo pipefail
command -v gh >/dev/null 2>&1 || { echo "ERROR: requiere GitHub CLI (gh)"; exit 1; }
[[ -f ".env" ]] || { echo "ERROR: .env no existe"; exit 1; }
APP="${_FLY_APP_NAME:-miAsociacion-wp}"
APP_PREFIX="$(echo "${APP^^}" | sed -E 's/[^A-Z0-9]+/_/g')"
echo "[push_github_secrets] Prefijo: ${APP_PREFIX}_<NOMBRE>"
while IFS='=' read -r key val; do
  [[ -z "$key" || "$key" =~ ^[[:space:]]*# ]] && continue
  CLEAN_KEY="${key#_}"
  SECRET_NAME="${APP_PREFIX}_${CLEAN_KEY^^}"
  gh secret set "$SECRET_NAME" --body "$val"
  echo "  + $SECRET_NAME"
done < .env
echo "[push_github_secrets] OK"
