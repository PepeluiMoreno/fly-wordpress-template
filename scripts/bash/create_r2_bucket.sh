#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source <(grep -v '^[[:space:]]*#' .env | grep -E '^[A-Za-z0-9_]+' || true); set +a; fi
: "${_CF_ACCOUNT_ID:?Define _CF_ACCOUNT_ID en .env}"
: "${_CF_API_TOKEN:?Define _CF_API_TOKEN en .env}"
: "${_R2_BUCKET:=wp-media}"
account="$_CF_ACCOUNT_ID"
auth="Authorization: Bearer $_CF_API_TOKEN"
echo "[create_r2_bucket] Account=$account Bucket=$_R2_BUCKET"
LIST=$(curl -s -H "$auth" "https://api.cloudflare.com/client/v4/accounts/$account/r2/buckets")
if ! echo "$LIST" | jq -e ".result[]?.name==\"$_R2_BUCKET\"" >/dev/null; then
  curl -s -X POST -H "$auth" -H "Content-Type: application/json" --data "{\"name\":\"$_R2_BUCKET\"}" "https://api.cloudflare.com/client/v4/accounts/$account/r2/buckets" >/dev/null
fi
RESP=$(curl -s -X POST -H "$auth" -H "Content-Type: application/json" --data "{\"name\":\"${_R2_BUCKET}-token\",\"permissions\":[{\"permission\":\"edit\",\"resources\":[\"com.cloudflare.api.account.${account}.r2.bucket.${_R2_BUCKET}\"]}]}" "https://api.cloudflare.com/client/v4/accounts/$account/r2/api_tokens")
ACCESS_KEY=$(echo "$RESP" | jq -r '.result.access_key_id')
SECRET_KEY=$(echo "$RESP" | jq -r '.result.secret_access_key')
[[ -n "$ACCESS_KEY" && "$ACCESS_KEY" != "null" ]] || { echo "ERROR creando credenciales R2"; echo "$RESP"; exit 1; }
ACCOUNT_ENDPOINT="https://${account}.r2.cloudflarestorage.com"
URL_BASE="${ACCOUNT_ENDPOINT}/${_R2_BUCKET}"
upsert () { local key="$1" val="$2"; if grep -qE "^${key}=" .env 2>/dev/null; then sed -i.bak -E "s|^${key}=.*|${key}=${val}|" .env; else echo "${key}=${val}" >> .env; fi; }
upsert "_R2_ACCESS_KEY_ID" "$ACCESS_KEY"
upsert "_R2_SECRET_ACCESS_KEY" "$SECRET_KEY"
upsert "_R2_URL_BASE" "$URL_BASE"
echo "[create_r2_bucket] OK"
echo "  _R2_ACCESS_KEY_ID=$ACCESS_KEY"
echo "  _R2_SECRET_ACCESS_KEY=<oculta>"
echo "  _R2_URL_BASE=$URL_BASE"
