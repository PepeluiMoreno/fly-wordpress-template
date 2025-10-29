#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source <(grep -v '^[[:space:]]*#' .env | grep -E '^[A-Za-z0-9_]+' || true); set +a; fi
: "${_DB_HOST:?Falta _DB_HOST}"
: "${_DB_PORT:?Falta _DB_PORT}"
: "${_DB_NAME:?Falta _DB_NAME}"
: "${_DB_USER:?Falta _DB_USER}"
: "${_DB_PASSWORD:?Falta _DB_PASSWORD}"
TMP_USER="wp_user_${RANDOM}"; TMP_PASS="$(openssl rand -hex 12)"
for i in {1..30}; do if mysql -u"$_DB_USER" -p"$_DB_PASSWORD" -h"$_DB_HOST" -P"$_DB_PORT" --ssl-mode=REQUIRED -e "SELECT 1" &>/dev/null; then break; fi; sleep 5; done
mysql -u"$_DB_USER" -p"$_DB_PASSWORD" -h"$_DB_HOST" -P"$_DB_PORT" --ssl-mode=REQUIRED <<SQL
CREATE DATABASE IF NOT EXISTS \`${_DB_NAME}\`;
CREATE USER IF NOT EXISTS '${TMP_USER}'@'%' IDENTIFIED BY '${TMP_PASS}';
GRANT ALL PRIVILEGES ON \`${_DB_NAME}\`.* TO '${TMP_USER}'@'%';
FLUSH PRIVILEGES;
SQL
upsert () { local key="$1" val="$2"; if grep -qE "^${key}=" .env 2>/dev/null; then sed -i.bak -E "s|^${key}=.*|${key}=${val}|" .env; else echo "${key}=${val}" >> .env; fi; }
upsert "_DB_USER" "$TMP_USER"; upsert "_DB_PASSWORD" "$TMP_PASS"
echo "[init_aiven_mysql] OK"
