#Requires -Version 5.1

$ErrorActionPreference = 'Stop'

if ($env:CI -ne $true -or $env:GITHUB_ACTIONS -ne $true) {
    throw 'This script is intended to be run in GitHub Actions CI environment only'
}

Write-Output "$Env:USERPROFILE\scoop\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
$WorkingRoot = "$PSScriptRoot\..\.."
$ConfigFile = "$Env:USERPROFILE\.config\scoop\config.json"

# Typical installation
& "$WorkingRoot\install.ps1"
scoop help
Remove-Item -Path "$Env:USERPROFILE\scoop" -Recurse -Force -ErrorAction SilentlyContinue

# Fall back to download zips when git not available
git config --global protocol.https.allow never
# Custom installation directory
$CustomScoopDir = "$Env:USERPROFILE\custom_scoop"
& "$WorkingRoot\install.ps1" -ScoopDir $CustomScoopDir
Write-Output "$CustomScoopDir\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
scoop help
if (Test-Path -Path $ConfigFile) {
    Get-Content -Raw -Path $ConfigFile | Write-Output
}
Remove-Item -Path $CustomScoopDir -Recurse -Force -ErrorAction SilentlyContinue

# Install from a local zip archive, without the main bucket
$LocalZip = "$Env:RUNNER_TEMP\scoop.zip"
Invoke-WebRequest -Uri 'https://github.com/ScoopInstaller/Scoop/archive/master.zip' -OutFile $LocalZip
$LocalSourceScoopDir = "$Env:USERPROFILE\local_source_scoop"
& "$WorkingRoot\install.ps1" -ScoopDir $LocalSourceScoopDir -ScoopAppRepoZip $LocalZip -NoMainBucket
Write-Output "$LocalSourceScoopDir\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
scoop help
if (Test-Path -Path "$LocalSourceScoopDir\buckets\main") {
    throw 'The main bucket must not be installed with -NoMainBucket'
}
Remove-Item -Path $LocalSourceScoopDir -Recurse -Force -ErrorAction SilentlyContinue

# Clone Scoop from a mirror; 'scoop update' keeps using the mirror and its default branch
git config --global --unset protocol.https.allow
$Mirror = ([Uri]"$Env:RUNNER_TEMP\scoop-mirror.git").AbsoluteUri
git clone -q --bare https://github.com/ScoopInstaller/Scoop.git "$Env:RUNNER_TEMP\scoop-mirror.git"
git -C "$Env:RUNNER_TEMP\scoop-mirror.git" branch -m master main
$MirrorScoopDir = "$Env:USERPROFILE\mirror_scoop"
& "$WorkingRoot\install.ps1" -ScoopDir $MirrorScoopDir -ScoopAppRepoGit $Mirror
Write-Output "$MirrorScoopDir\shims" | Out-File -FilePath $env:GITHUB_PATH -Encoding utf8 -Append
scoop update
if ($LASTEXITCODE -ne 0) {
    throw "'scoop update' failed with exit code $LASTEXITCODE"
}
$Origin = git -C "$MirrorScoopDir\apps\scoop\current" config remote.origin.url
if ($Origin -ne $Mirror) {
    throw "'scoop update' changed the origin from '$Mirror' to '$Origin'"
}
$Branch = git -C "$MirrorScoopDir\apps\scoop\current" branch --show-current
if ($Branch -ne 'main') {
    throw "'scoop update' changed the branch from 'main' to '$Branch'"
}
