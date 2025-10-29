$ErrorActionPreference = "Stop"
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw "Requiere GitHub CLI (gh)" }
if (-not (Test-Path ".env")) { throw ".env no existe" }
$APP = $env:_FLY_APP_NAME
if (-not $APP) { $line = (Select-String -Path ".env" -Pattern "^_FLY_APP_NAME=").Line; if ($line) { $APP = $line.Split("=")[1].Trim() } else { $APP = "miAsociacion-wp" } }
$APP_PREFIX = ($APP.ToUpper() -replace "[^A-Z0-9]", "_")
Get-Content ".env" | % {
  if (-not $_ -or $_.Trim().StartsWith("#")) { return }
  $parts = $_.Split("=",2); if ($parts.Count -lt 2) { return }
  $key = $parts[0].Trim(); $val = $parts[1].Trim()
  $clean = $key.TrimStart("_").ToUpper()
  $secretName = "${APP_PREFIX}_${clean}"
  gh secret set $secretName --body "$val"
  Write-Host "  + $secretName"
}
Write-Host "[push_github_secrets.ps1] OK"
