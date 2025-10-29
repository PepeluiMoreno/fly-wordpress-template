#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source <(grep -v '^[[:space:]]*#' .env | grep -E '^[A-Za-z0-9_]+' || true); set +a; fi
: "${_AIVEN_API_TOKEN:?Define _AIVEN_API_TOKEN en .env}"
: "${_AIVEN_PROJECT:?Define _AIVEN_PROJECT en .env}"
: "${_AIVEN_CLOUD:?Define _AIVEN_CLOUD en .env}"
: "${_DB_NAME:=db_miAsociacion}"
: "${_FLY_APP_NAME:=miAsociacion-wp}"
: "${_AIVEN_PLAN:=startup-4}"
AUTH="Authorization: Bearer ${_AIVEN_API_TOKEN}"
BASE="https://api.aiven.io/v1"
SERVICE_NAME="${_AIVEN_SERVICE_NAME:-${_FLY_APP_NAME}-mysql}"
EXISTS=$(curl -s -H "$AUTH" "$BASE/project/${_AIVEN_PROJECT}/service/${SERVICE_NAME}" | jq -r '.service.service_name // empty' || true)
if [[ -z "$EXISTS" ]]; then
  CREATE_PAYLOAD=$(jq -n --arg cloud "$_AIVEN_CLOUD" --arg plan "$_AIVEN_PLAN" --arg name "$SERVICE_NAME" '{cloud:$cloud,plan:$plan,service_name:$name,service_type:"mysql"}')
  curl -s -X POST -H "$AUTH" -H "Content-Type: application/json" -d "$CREATE_PAYLOAD" "$BASE/project/${_AIVEN_PROJECT}/service" >/dev/null
fi
for i in {1..60}; do STATE=$(curl -s -H "$AUTH" "$BASE/project/${_AIVEN_PROJECT}/service/${SERVICE_NAME}" | jq -r '.service.state // empty'); [[ "$STATE" == "RUNNING" ]] && break; sleep 5; done
[[ "$STATE" == "RUNNING" ]] || { echo "ERROR estado=$STATE"; exit 1; }
if [[ "$_DB_NAME" != "defaultdb" ]]; then curl -s -X POST -H "$AUTH" -H "Content-Type: application/json" -d "{\"database\":\"${_DB_NAME}\"}" "$BASE/project/${_AIVEN_PROJECT}/service/${SERVICE_NAME}/database" >/dev/null || true; fi
INFO=$(curl -s -H "$AUTH" "$BASE/project/${_AIVEN_PROJECT}/service/${SERVICE_NAME}/connection_info")
HOST=$(echo "$INFO" | jq -r '.connection_info.service_host'); PORT=$(echo "$INFO" | jq -r '.connection_info.service_port'); USER=$(echo "$INFO" | jq -r '.connection_info.username // "avnadmin"'); PASS=$(echo "$INFO" | jq -r '.connection_info.password')
[[ -n "$HOST" && -n "$PORT" && -n "$PASS" ]] || { echo "ERROR sin connection_info"; echo "$INFO"; exit 1; }
upsert () { local key="$1" val="$2"; if grep -qE "^${key}=" .env 2>/dev/null; then sed -i.bak -E "s|^${key}=.*|${key}=${val}|" .env; else echo "${key}=${val}" >> .env; fi; }
upsert "_AIVEN_SERVICE_NAME" "$SERVICE_NAME"; upsert "_DB_HOST" "$HOST"; upsert "_DB_PORT" "$PORT"; upsert "_DB_NAME" "$_DB_NAME"; upsert "_DB_USER" "$USER"; upsert "_DB_PASSWORD" "$PASS"
echo "[create_aiven_mysql] OK"
