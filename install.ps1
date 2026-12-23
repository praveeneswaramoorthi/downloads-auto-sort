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
$files = @(
    'Sort-Core.ps1', 'Sort-Downloads.ps1', 'Watch-Downloads.ps1', 'Undo-Sort.ps1',
    'start-watcher.vbs', 'SortNow.bat', 'Undo.bat'
)

# 1. Copy app files
New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
foreach ($f in $files) {
    $from = Join-Path $src $f
    if (-not (Test-Path -LiteralPath $from)) { throw "Missing file: $from" }
    Copy-Item -LiteralPath $from -Destination (Join-Path $InstallDir $f) -Force
}
Write-Host "App files copied to: $InstallDir"

# 2. Create default config.json (only if the user does not have one yet)
$dataDir = Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort'
New-Item -ItemType Directory -Path $dataDir -Force | Out-Null
$cfgTarget = Join-Path $dataDir 'config.json'
if (-not (Test-Path -LiteralPath $cfgTarget)) {
    Copy-Item -LiteralPath (Join-Path $src 'config.example.json') -Destination $cfgTarget -Force
    Write-Host "Default config created: $cfgTarget"
} else {
    Write-Host "Keeping existing config: $cfgTarget"
}

# 3. Stop any watcher that is already running
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match '-File\s+"?[^"]*Watch-Downloads\.ps1' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 800

# 4. Optional: sort the files that are in Downloads right now
if ($SortExisting) {
    Write-Host 'Sorting existing files in Downloads...'
    & (Join-Path $InstallDir 'Sort-Downloads.ps1')
}

# 5. Register scheduled task:
#    - starts hidden at logon (20s delay)
#    - also "pokes" the watcher every 15 minutes, so if it ever crashed it comes back
$user      = "$env:USERDOMAIN\$env:USERNAME"
$action    = New-ScheduledTaskAction -Execute 'wscript.exe' -Argument ('"{0}"' -f (Join-Path $InstallDir 'start-watcher.vbs'))
$tLogon    = New-ScheduledTaskTrigger -AtLogOn -User $user
$tLogon.Delay = 'PT20S'
$tHeal     = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddMinutes(5)) `
                -RepetitionInterval (New-TimeSpan -Minutes 15) `
                -RepetitionDuration (New-TimeSpan -Days 3650)
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -StartWhenAvailable
$settings.ExecutionTimeLimit = 'PT0S'
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger @($tLogon, $tHeal) -Settings $settings -Principal $principal `
    -Description 'Moves downloaded files into category folders (hidden watcher)' -Force | Out-Null
Write-Host "Scheduled task registered: $TaskName (starts at logon, self-heals every 15 min)"

# 6. Start the watcher now
Start-Process -FilePath 'wscript.exe' -ArgumentList ('"{0}"' -f (Join-Path $InstallDir 'start-watcher.vbs')) -WindowStyle Hidden
Start-Sleep -Seconds 3

$running = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
    Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match '-File\s+"?[^"]*Watch-Downloads\.ps1' }

if ($running) {
    Write-Host ("Watcher is running (PID {0}). New downloads will be sorted automatically." -f $running[0].ProcessId)
} else {
    Write-Warning "Watcher did not start. Try double-clicking start-watcher.vbs in $InstallDir"
}

Write-Host ''
Write-Host "Config   : $cfgTarget"
Write-Host "Move log : $dataDir\sort.log"
Write-Host "Sort now : double-click SortNow.bat in $InstallDir"
Write-Host "Undo     : double-click Undo.bat in $InstallDir"
Write-Host "Uninstall: powershell -ExecutionPolicy Bypass -File `"$(Join-Path $src 'uninstall.ps1')`""
