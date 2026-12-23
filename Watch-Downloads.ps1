# Background watcher: one hidden process, checks Downloads every few seconds
$ErrorActionPreference = 'SilentlyContinue'
. "$PSScriptRoot\Sort-Core.ps1"

# only one watcher instance per user session
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\DownloadsAutoSortWatcher', [ref]$created)
if (-not $created) { exit }

Write-LogLine -Path $script:WatchLog -Line ("{0}  watcher started (pid {1})" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $PID)

try {
    while ($true) {
        Invoke-DownloadsSort | Out-Null
        Start-Sleep -Seconds $script:IntervalSeconds
    }
} finally {
    Write-LogLine -Path $script:WatchLog -Line ("{0}  watcher stopped" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
    $mutex.ReleaseMutex()
}
