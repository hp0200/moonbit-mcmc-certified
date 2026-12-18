# Activate the MSVC x64 developer environment in the current PowerShell session.
#
# Usage (dot-source so environment changes persist in your shell):
#   . .\scripts\env.ps1
#
# MoonBit's Windows native backend requires MSVC Build Tools and the Windows SDK.
# Standalone LLVM or MinGW toolchains are not sufficient for MoonBit native on
# Windows because the bundled runtime currently has MSVC-only code paths.

$ErrorActionPreference = 'Stop'

function Find-MsvcInstallationPath {
  $programFilesX86 = ${env:ProgramFiles(x86)}
  $vswhereCandidates = @(
    (Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'),
    (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\Installer\vswhere.exe')
  )
  foreach ($vswhere in $vswhereCandidates) {
    if (Test-Path -LiteralPath $vswhere) {
      $found = & $vswhere -latest -products * `
        -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 `
        -property installationPath 2>$null
      if ($found) {
        return ($found | Select-Object -First 1).Trim()
      }
    }
  }
  $fallbacks = @(
    'C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools',
    'C:\Program Files\Microsoft Visual Studio\2022\BuildTools',
    'C:\Program Files\Microsoft Visual Studio\2022\Community',
    'C:\Program Files\Microsoft Visual Studio\2022\Professional',
    'C:\Program Files\Microsoft Visual Studio\2022\Enterprise'
  )
  foreach ($candidate in $fallbacks) {
    $vcvars = Join-Path $candidate 'VC\Auxiliary\Build\vcvars64.bat'
    if (Test-Path -LiteralPath $vcvars) {
      return $candidate
    }
  }
  return $null
}

$vsRoot = Find-MsvcInstallationPath
if (-not $vsRoot) {
  throw @'
MSVC Build Tools were not found. Install them with:
  winget install --id Microsoft.VisualStudio.2022.BuildTools --exact --silent `
    --accept-package-agreements --accept-source-agreements `
    --override "--wait --quiet --norestart --add Microsoft.VisualStudio.Workload.VCTools --add Microsoft.VisualStudio.Component.VC.Tools.x86.x64 --add Microsoft.VisualStudio.Component.Windows11SDK.26100"
'@
}

$devShell = Join-Path $vsRoot 'Common7\Tools\Launch-VsDevShell.ps1'
if (Test-Path -LiteralPath $devShell) {
  & $devShell -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
} else {
  $vcvars = Join-Path $vsRoot 'VC\Auxiliary\Build\vcvars64.bat'
  if (-not (Test-Path -LiteralPath $vcvars)) {
    throw "Neither Launch-VsDevShell.ps1 nor vcvars64.bat was found under $vsRoot"
  }
  $environmentLines = & cmd.exe /c "`"$vcvars`" >nul && set"
  foreach ($line in $environmentLines) {
    if ($line -match '^([^=]+)=(.*)$') {
      [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process')
    }
  }
}

$cl = Get-Command cl.exe -ErrorAction SilentlyContinue
if (-not $cl) {
  throw 'cl.exe was not found after activating the Visual Studio developer environment.'
}
Write-Host "MSVC ready: $($cl.Source)"
