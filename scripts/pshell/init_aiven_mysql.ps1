$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
Set-Location $root
if (Test-Path ".env") { Get-Content ".env" | % { if(-not $_ -or $_.Trim().StartsWith("#")){return}; $kv=$_.Split("=",2); if($kv.Count -eq 2){ Set-Item -Path "env:$($kv[0])" -Value $kv[1] } } }
foreach ($req in "_DB_HOST","_DB_PORT","_DB_NAME","_DB_USER","_DB_PASSWORD") { if (-not (Get-Item -Path "env:$req" -ErrorAction SilentlyContinue)) { throw "Falta $req en .env" } }
$tmpUser = "wp_user_$([System.Guid]::NewGuid().ToString().Substring(0,8))"
$rand = (48..57 + 65..90 + 97..122) | Get-Random -Count 24 | ForEach-Object {[char]$_}
$tmpPass = -join $rand
for ($i=0; $i -lt 30; $i++) { $cmd = "mysql -u$env:_DB_USER -p$env:_DB_PASSWORD -h$env:_DB_HOST -P$env:_DB_PORT --ssl-mode=REQUIRED -e `"SELECT 1`""; if (Invoke-Expression $cmd -ErrorAction SilentlyContinue) { break }; Start-Sleep -Seconds 5 }
$mysqlCmd = @"
CREATE DATABASE IF NOT EXISTS `$env:_DB_NAME`;
CREATE USER IF NOT EXISTS '$tmpUser'@'%' IDENTIFIED BY '$tmpPass';
GRANT ALL PRIVILEGES ON `$env:_DB_NAME`.* TO '$tmpUser'@'%';
FLUSH PRIVILEGES;
"@
& mysql "-u$env:_DB_USER" "-p$env:_DB_PASSWORD" "-h$env:_DB_HOST" "-P$env:_DB_PORT" "--ssl-mode=REQUIRED" "-e" $mysqlCmd
function Upsert-Line($key, $val){ $lines = if(Test-Path ".env"){ Get-Content ".env"} else { @() }; $found=$false; for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match "^$key="){ $lines[$i] = "$key=$val"; $found=$true; break } } if(-not $found){ $lines += "$key=$val" } Set-Content ".env" $lines }
Upsert-Line "_DB_USER" $tmpUser; Upsert-Line "_DB_PASSWORD" $tmpPass
Write-Host "[init_aiven_mysql.ps1] OK. Usuario WP: $tmpUser"
