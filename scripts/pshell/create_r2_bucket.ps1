$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $PSCommandPath)
Set-Location $root
if (Test-Path ".env") { Get-Content ".env" | % { if(-not $_ -or $_.Trim().StartsWith("#")){return}; $kv=$_.Split("=",2); if($kv.Count -eq 2){ Set-Item -Path "env:$($kv[0])" -Value $kv[1] } } }
if (-not $env:_CF_ACCOUNT_ID) { throw "Define _CF_ACCOUNT_ID en .env" }
if (-not $env:_CF_API_TOKEN)  { throw "Define _CF_API_TOKEN en .env" }
if (-not $env:_R2_BUCKET)     { $env:_R2_BUCKET = "wp-media" }
$hdr = @{ Authorization = "Bearer $($env:_CF_API_TOKEN)"; "Content-Type" = "application/json" }
$acct = $env:_CF_ACCOUNT_ID; $bucket = $env:_R2_BUCKET
$list = Invoke-RestMethod -Uri "https://api.cloudflare.com/client/v4/accounts/$acct/r2/buckets" -Headers $hdr -Method GET
if ($list.result.name -contains $bucket) {} else { $body = @{ name = $bucket } | ConvertTo-Json; Invoke-RestMethod -Uri "https://api.cloudflare.com/client/v4/accounts/$acct/r2/buckets" -Headers $hdr -Method POST -Body $body | Out-Null }
$perm = @{ name = "$bucket-token"; permissions = @(@{ permission = "edit"; resources = @("com.cloudflare.api.account.$acct.r2.bucket.$bucket") }) } | ConvertTo-Json -Depth 5
$tok = Invoke-RestMethod -Uri "https://api.cloudflare.com/client/v4/accounts/$acct/r2/api_tokens" -Headers $hdr -Method POST -Body $perm
$access = $tok.result.access_key_id; $secret = $tok.result.secret_access_key
if (-not $access) { throw "Error creando credenciales R2" }
$accountEndpoint = "https://$acct.r2.cloudflarestorage.com"; $urlBase = "$accountEndpoint/$bucket"
function Upsert-Line($key, $val){ $lines = if(Test-Path ".env"){ Get-Content ".env"} else { @() }; $found=$false; for($i=0;$i -lt $lines.Count;$i++){ if($lines[$i] -match "^$key="){ $lines[$i] = "$key=$val"; $found=$true; break } } if(-not $found){ $lines += "$key=$val" } Set-Content ".env" $lines }
Upsert-Line "_R2_ACCESS_KEY_ID" $access; Upsert-Line "_R2_SECRET_ACCESS_KEY" $secret; Upsert-Line "_R2_URL_BASE" $urlBase
Write-Host "[create_r2_bucket.ps1] OK"
