# Downloads Auto Sort - uninstaller
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
#   powershell -ExecutionPolicy Bypass -File .\uninstall.ps1 -RemoveLogs
#
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort\app'),
    [string]$TaskName   = 'Downloads Auto Sort',
    [switch]$RemoveLogs
)

$ErrorActionPreference = 'SilentlyContinue'

# 1. Stop the watcher
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match '-File\s+"?[^"]*Watch-Downloads\.ps1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

# 2. Remove the scheduled task
Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false

# 3. Remove installed app files
if (Test-Path -LiteralPath $InstallDir) {
    Remove-Item -LiteralPath $InstallDir -Recurse -Force
}

# 4. Optional: remove logs too
if ($RemoveLogs) {
    Remove-Item -LiteralPath (Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort') -Recurse -Force
}

Write-Host 'Downloads Auto Sort uninstalled. Files you already downloaded are untouched.'
