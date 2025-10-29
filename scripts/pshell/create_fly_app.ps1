$ErrorActionPreference = "Stop"
if (Test-Path ".env") { Get-Content ".env" | % { if(-not $_ -or $_.Trim().StartsWith("#")){return}; $kv=$_.Split("=",2); if($kv.Count -eq 2){ Set-Item -Path "env:$($kv[0])" -Value $kv[1] } } }
$region  = if ($env:_FLY_REGION) { $env:_FLY_REGION } else { "cdg" }
$appName = if ($env:_FLY_APP_NAME){ $env:_FLY_APP_NAME } else { "miAsociacion-wp" }
if ((fly apps list | Out-String) -notmatch [Regex]::Escape($appName)) { fly apps create $appName | Out-Null }
fly regions set $region -a $appName | Out-Null
if ((fly volumes list -a $appName | Out-String) -notmatch "wp_content") { fly volumes create wp_content --size 3 --region $region -a $appName | Out-Null }
Write-Host "[create_fly_app.ps1] OK"
