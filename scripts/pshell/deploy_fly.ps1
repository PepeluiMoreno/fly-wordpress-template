$ErrorActionPreference = "Stop"
if (Test-Path ".env") { Get-Content ".env" | % { if(-not $_ -or $_.Trim().StartsWith("#")){return}; $kv=$_.Split("=",2); if($kv.Count -eq 2){ Set-Item -Path "env:$($kv[0])" -Value $kv[1] } } }
$appName = if ($env:_FLY_APP_NAME){ $env:_FLY_APP_NAME } else { "miAsociacion-wp" }
$region  = if ($env:_FLY_REGION){ $env:_FLY_REGION } else { "cdg" }
if ((fly volumes list -a $appName | Out-String) -notmatch "wp_content") { fly volumes create wp_content --size 3 --region $region -a $appName | Out-Null }
$dbPort = if ($env:_DB_PORT){ $env:_DB_PORT } else { "3306" }
$WORDPRESS_DB_HOST = "{0}:{1}" -f $env:_DB_HOST, $dbPort
$WORDPRESS_DB_USER = $env:_DB_USER
$WORDPRESS_DB_PASSWORD = $env:_DB_PASSWORD
$WORDPRESS_DB_NAME = $env:_DB_NAME
$WP_HOME = $env:_WP_URL
$WP_SITEURL = $env:_WP_URL
$WORDPRESS_CONFIG_EXTRA = "define('MYSQL_CLIENT_FLAGS', MYSQLI_CLIENT_SSL); define('MYSQL_SSL_VERIFY_SERVER_CERT', false);"
fly secrets set WORDPRESS_DB_HOST="$WORDPRESS_DB_HOST" WORDPRESS_DB_USER="$WORDPRESS_DB_USER" WORDPRESS_DB_PASSWORD="$WORDPRESS_DB_PASSWORD" WORDPRESS_DB_NAME="$WORDPRESS_DB_NAME" WP_HOME="$WP_HOME" WP_SITEURL="$WP_SITEURL" WORDPRESS_CONFIG_EXTRA="$WORDPRESS_CONFIG_EXTRA" -a $appName
if ($env:_R2_ACCESS_KEY_ID -and $env:_R2_SECRET_ACCESS_KEY -and $env:_R2_BUCKET -and $env:_R2_URL_BASE) { fly secrets set R2_ACCESS_KEY_ID="$env:_R2_ACCESS_KEY_ID" R2_SECRET_ACCESS_KEY="$env:_R2_SECRET_ACCESS_KEY" R2_BUCKET="$env:_R2_BUCKET" R2_URL_BASE="$env:_R2_URL_BASE" -a $appName }
fly deploy --remote-only -a $appName
Write-Host "[deploy_fly.ps1] OK → https://$appName.fly.dev"
