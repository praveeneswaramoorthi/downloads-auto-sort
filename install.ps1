# Downloads Auto Sort - installer
# Installs for the CURRENT USER only. No admin rights needed.
#
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -SortExisting
#
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort\app'),
    [string]$TaskName   = 'Downloads Auto Sort',
    [switch]$SortExisting
)

$ErrorActionPreference = 'Stop'

$src   = $PSScriptRoot
$files = @('Sort-Core.ps1', 'Sort-Downloads.ps1', 'Watch-Downloads.ps1', 'start-watcher.vbs')

# 1. Copy app files
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
foreach ($f in $files) {
    $from = Join-Path $src $f
    if (-not (Test-Path -LiteralPath $from)) { throw "Missing file: $from" }
    Copy-Item -LiteralPath $from -Destination (Join-Path $InstallDir $f) -Force
}
Write-Host "App files copied to: $InstallDir"

# 2. Stop any watcher that is already running
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -like '*Watch-Downloads.ps1*' -and $_.ProcessId -ne $PID } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 800

# 3. Optional: sort the files that are in Downloads right now
if ($SortExisting) {
    Write-Host 'Sorting existing files in Downloads...'
    & (Join-Path $InstallDir 'Sort-Downloads.ps1')
}

# 4. Register scheduled task (runs hidden at logon, 20s delay)
$user     = "$env:USERDOMAIN\$env:USERNAME"
$action   = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('"{0}"' -f (Join-Path $InstallDir 'start-watcher.vbs'))
$trigger  = New-ScheduledTaskTrigger -AtLogOn -User $user
$trigger.Delay = 'PT20S'
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -StartWhenAvailable
$settings.ExecutionTimeLimit = 'PT0S'
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal `
    -Description 'Moves downloaded files into category folders (hidden watcher)' -Force | Out-Null
Write-Host "Scheduled task registered: $TaskName (starts at logon)"

# 5. Start the watcher now
Start-Process -FilePath 'wscript.exe' -ArgumentList ('"{0}"' -f (Join-Path $InstallDir 'start-watcher.vbs')) -WindowStyle Hidden
Start-Sleep -Seconds 3

$running = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.CommandLine -like '*Watch-Downloads.ps1*' -and $_.ProcessId -ne $PID }

if ($running) {
    Write-Host ("Watcher is running (PID {0}). New downloads will be sorted automatically." -f $running[0].ProcessId)
} else {
    Write-Warning "Watcher did not start. Try double-clicking start-watcher.vbs in $InstallDir"
}

Write-Host ''
Write-Host "Move log : $env:LOCALAPPDATA\DownloadsAutoSort\sort.log"
Write-Host "Uninstall: powershell -ExecutionPolicy Bypass -File `"$(Join-Path $src 'uninstall.ps1')`""
