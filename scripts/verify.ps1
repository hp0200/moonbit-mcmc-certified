# Run formatting, checking, and the full four-backend test matrix.
#
# Usage:
#   pwsh -File .\scripts\verify.ps1

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath $repositoryRoot
try {
  if ($env:OS -eq 'Windows_NT') {
    . (Join-Path $PSScriptRoot 'env.ps1')
  }

  moon fmt --check
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  moon check --deny-warn
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

  foreach ($backend in @('wasm', 'wasm-gc', 'js', 'native')) {
    Write-Host "=== moon test --target $backend --deny-warn ==="
    moon test --target $backend --deny-warn
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  }
} finally {
  Pop-Location
}
