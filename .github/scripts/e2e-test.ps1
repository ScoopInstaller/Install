#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

if ($env:CI -ne $true -or $env:GITHUB_ACTIONS -ne $true) {
    throw 'This script is intended to be run in GitHub Actions CI environment only'
}

Write-Output "$Env:USERPROFILE\scoop\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
$WorkingRoot = "$PSScriptRoot\..\.."
$ConfigFile = "$Env:USERPROFILE\.config\scoop\config.json"

# Typical installation
Write-Output '::group::Typical installation'
& "$WorkingRoot\install.ps1"
scoop help
Remove-Item -Path "$Env:USERPROFILE\scoop" -Recurse -Force -ErrorAction SilentlyContinue | Out-Null
Write-Output '::endgroup::'

# Fall back to download zips when git not available
git config --global protocol.https.allow never
# Custom installation directory
Write-Output '::group::Custom installation directory'
$CustomScoopDir = "$Env:USERPROFILE\custom_scoop"
& "$WorkingRoot\install.ps1" -ScoopDir $CustomScoopDir
Write-Output "$CustomScoopDir\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
scoop help
if (Test-Path -Path $ConfigFile) {
    Get-Content -Raw -Path $ConfigFile | Write-Output
}
Remove-Item -Path $CustomScoopDir -Recurse -Force -ErrorAction SilentlyContinue | Out-Null
git config --global --unset protocol.https.allow
Write-Output '::endgroup::'

# Force installation into pre-populated directories
Write-Output '::group::Force installation'
$ForceScoopDir = "$Env:USERPROFILE\force_scoop"
$ForceScoopGlobalDir = "$Env:USERPROFILE\force_scoop_global"
New-Item -Path $ForceScoopDir -ItemType Directory -Force | Out-Null
New-Item -Path $ForceScoopGlobalDir -ItemType Directory -Force | Out-Null
$ForceScoopMarker = Join-Path $ForceScoopDir 'marker.txt'
$ForceGlobalMarker = Join-Path $ForceScoopGlobalDir 'marker.txt'
Set-Content -Path $ForceScoopMarker -Value 'keep'
Set-Content -Path $ForceGlobalMarker -Value 'keep'
$ForceOutput = & "$WorkingRoot\install.ps1" -ScoopDir $ForceScoopDir -ScoopGlobalDir $ForceScoopGlobalDir -Force 2>&1 | Out-String
if ($ForceOutput -notmatch 'WARNING: Eager checks skipped') {
    throw 'Expected -Force warning was not emitted'
}
if (-not (Test-Path -Path $ForceScoopMarker)) {
    throw 'Existing file in Scoop directory was not preserved'
}
if (-not (Test-Path -Path $ForceGlobalMarker)) {
    throw 'Existing file in Scoop global directory was not preserved'
}
Write-Output "$ForceScoopDir\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
scoop help
Remove-Item -Path $ForceScoopDir -Recurse -Force -ErrorAction SilentlyContinue | Out-Null
Remove-Item -Path $ForceScoopGlobalDir -Recurse -Force -ErrorAction SilentlyContinue | Out-Null
Write-Output '::endgroup::'
