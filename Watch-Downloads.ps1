# Background watcher: one hidden process, checks Downloads every 5 seconds
$ErrorActionPreference = 'SilentlyContinue'
. "$PSScriptRoot\Sort-Core.ps1"

# only one watcher instance per user session
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\DownloadsAutoSortWatcher', [ref]$created)
if (-not $created) { exit }

Add-Content -LiteralPath (Join-Path $script:LogDir 'watch.log') -Value ("{0}  watcher started (pid {1})" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $PID)

try {
    while ($true) {
        Invoke-DownloadsSort | Out-Null
        Start-Sleep -Seconds 5
    }
} finally {
    Add-Content -LiteralPath (Join-Path $script:LogDir 'watch.log') -Value ("{0}  watcher stopped" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    $mutex.ReleaseMutex()
}
