#!/usr/bin/env bash
set -euo pipefail
if [[ -f ".env" ]]; then set -a; source <(grep -v '^[[:space:]]*#' .env | grep -E '^[A-Za-z0-9_]+' || true); set +a; fi
: "${_FLY_APP_NAME:=miAsociacion-wp}"
: "${_FLY_REGION:=cdg}"
if ! fly volumes list -a "${_FLY_APP_NAME}" | grep -q "wp_content"; then fly volumes create wp_content --size 3 --region "${_FLY_REGION}" -a "${_FLY_APP_NAME}"; fi
: "${_DB_PORT:=3306}"
WORDPRESS_DB_HOST="${_DB_HOST}:${_DB_PORT}"
WORDPRESS_DB_USER="${_DB_USER}"
WORDPRESS_DB_PASSWORD="${_DB_PASSWORD}"
WORDPRESS_DB_NAME="${_DB_NAME}"
WP_HOME="${_WP_URL}"
WP_SITEURL="${_WP_URL}"
WORDPRESS_CONFIG_EXTRA="define('MYSQL_CLIENT_FLAGS', MYSQLI_CLIENT_SSL); define('MYSQL_SSL_VERIFY_SERVER_CERT', false);"
fly secrets set WORDPRESS_DB_HOST="${WORDPRESS_DB_HOST}" WORDPRESS_DB_USER="${WORDPRESS_DB_USER}" WORDPRESS_DB_PASSWORD="${WORDPRESS_DB_PASSWORD}" WORDPRESS_DB_NAME="${WORDPRESS_DB_NAME}" WP_HOME="${WP_HOME}" WP_SITEURL="${WP_SITEURL}" WORDPRESS_CONFIG_EXTRA="${WORDPRESS_CONFIG_EXTRA}" -a "${_FLY_APP_NAME}"
if [[ -n "${_R2_ACCESS_KEY_ID:-}" && -n "${_R2_SECRET_ACCESS_KEY:-}" && -n "${_R2_BUCKET:-}" && -n "${_R2_URL_BASE:-}" ]]; then fly secrets set R2_ACCESS_KEY_ID="${_R2_ACCESS_KEY_ID}" R2_SECRET_ACCESS_KEY="${_R2_SECRET_ACCESS_KEY}" R2_BUCKET="${_R2_BUCKET}" R2_URL_BASE="${_R2_URL_BASE}" -a "${_FLY_APP_NAME}"; fi
fly deploy --remote-only -a "${_FLY_APP_NAME}"
echo "[deploy_fly] OK → https://${_FLY_APP_NAME}.fly.dev"
