$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
Set-Location $root
if (Test-Path ".env") { Get-Content ".env" | % { if(-not $_ -or $_.Trim().StartsWith("#")){return}; $kv=$_.Split("=",2); if($kv.Count -eq 2){ Set-Item -Path "env:$($kv[0])" -Value $kv[1] } } }
function Upsert-Line($key, $val){ $lines = if(Test-Path ".env"){ Get-Content ".env"} else { @() }; $found=$false; for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match "^$key="){ $lines[$i] = "$key=$val"; $found=$true; break } } if(-not $found){ $lines += "$key=$val" } Set-Content ".env" $lines }
if (-not $env:_AIVEN_API_TOKEN) { throw "Define _AIVEN_API_TOKEN en .env" }
if (-not $env:_AIVEN_PROJECT)   { throw "Define _AIVEN_PROJECT en .env" }
if (-not $env:_AIVEN_CLOUD)     { throw "Define _AIVEN_CLOUD en .env (p.ej. google-europe-west1)" }
$BASE = "https://api.aiven.io/v1"; $HDR  = @{ Authorization = "Bearer $($env:_AIVEN_API_TOKEN)"; "Content-Type" = "application/json" }
if (-not $env:_FLY_APP_NAME) { $env:_FLY_APP_NAME = "miAsociacion-wp" }
$service = if ($env:_AIVEN_SERVICE_NAME) { $env:_AIVEN_SERVICE_NAME } else { "$($env:_FLY_APP_NAME)-mysql" }
$dbname  = if ($env:_DB_NAME) { $env:_DB_NAME } else { "db_miAsociacion" }
$plan    = if ($env:_AIVEN_PLAN) { $env:_AIVEN_PLAN } else { "startup-4" }
try { $svc = Invoke-RestMethod -Uri "$BASE/project/$($env:_AIVEN_PROJECT)/service/$service" -Headers $HDR -Method GET; $exists=$true } catch { $exists=$false }
if (-not $exists) { $body = @{ cloud=$env:_AIVEN_CLOUD; plan=$plan; service_name=$service; service_type="mysql" } | ConvertTo-Json; Invoke-RestMethod -Uri "$BASE/project/$($env:_AIVEN_PROJECT)/service" -Headers $HDR -Method POST -Body $body | Out-Null }
for ($i=0;$i -lt 60;$i++){ $svc = Invoke-RestMethod -Uri "$BASE/project/$($env:_AIVEN_PROJECT)/service/$service" -Headers $HDR -Method GET; if ($svc.service.state -eq "RUNNING"){ break }; Start-Sleep -Seconds 5 }
if ($svc.service.state -ne "RUNNING") { throw "Servicio no RUNNING" }
if ($dbname -ne "defaultdb") { $dbb = @{ database = $dbname } | ConvertTo-Json; try { Invoke-RestMethod -Uri "$BASE/project/$($env:_AIVEN_PROJECT)/service/$service/database" -Headers $HDR -Method POST -Body $dbb | Out-Null } catch {} }
$ci = Invoke-RestMethod -Uri "$BASE/project/$($env:_AIVEN_PROJECT)/service/$service/connection_info" -Headers $HDR -Method GET
$host = $ci.connection_info.service_host; $port = $ci.connection_info.service_port; $user = if ($ci.connection_info.username){$ci.connection_info.username}else{"avnadmin"}; $pass = $ci.connection_info.password
if (-not $host -or -not $port -or -not $pass) { throw "No connection_info" }
Upsert-Line "_AIVEN_SERVICE_NAME" $service; Upsert-Line "_DB_HOST" $host; Upsert-Line "_DB_PORT" $port; Upsert-Line "_DB_NAME" $dbname; Upsert-Line "_DB_USER" $user; Upsert-Line "_DB_PASSWORD" $pass
Write-Host "[create_aiven_mysql.ps1] OK"
