#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source <(grep -v '^[[:space:]]*#' .env | grep -E '^[A-Za-z0-9_]+' || true); set +a; fi
: "${_FLY_REGION:=cdg}"
: "${_FLY_APP_NAME:=miAsociacion-wp}"
echo "[create_fly_app] app='${_FLY_APP_NAME}' region='${_FLY_REGION}'"
if ! fly apps list | grep -q "^${_FLY_APP_NAME}\b"; then fly apps create "${_FLY_APP_NAME}"; else echo "[create_fly_app] app ya existe"; fi
fly regions set "${_FLY_REGION}" -a "${_FLY_APP_NAME}"
if ! fly volumes list -a "${_FLY_APP_NAME}" | grep -q "wp_content"; then fly volumes create wp_content --size 3 --region "${_FLY_REGION}" -a "${_FLY_APP_NAME}"; fi
echo "[create_fly_app] OK"
