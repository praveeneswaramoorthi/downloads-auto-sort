# Show Downloads Auto Sort watcher status, paused state, and folder statistics.
. "$PSScriptRoot\Sort-Core.ps1"

$watcherRunning = $false
try {
    $procs = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -like '*Watch-Downloads.ps1*' }
    if ($procs) { $watcherRunning = $true }
} catch { }

$paused = Test-SortPaused
$totalLogged = 0
if (Test-Path -LiteralPath $script:Log) {
    $totalLogged = @(Get-Content -LiteralPath $script:Log | Where-Object { $_ -match '^\d{4}-\d{2}-\d{2}' }).Count
}

Write-Host "=== $script:AppName Status ==="
Write-Host ("Watcher : {0}" -f ($(if ($watcherRunning) { 'RUNNING' } else { 'STOPPED' })))
Write-Host ("Sorting : {0}" -f ($(if ($paused) { 'PAUSED' } else { 'ACTIVE' })))
Write-Host ("Source  : {0}" -f $script:Root)
Write-Host ("Dest    : {0}" -f $script:DestRoot)
Write-Host ("Logged  : {0} move(s) in sort.log" -f $totalLogged)
Write-Host ''
Write-Host 'Category summary:'

$dirs = Get-ChildItem -LiteralPath $script:DestRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name
foreach ($d in $dirs) {
    $files = @(Get-ChildItem -LiteralPath $d.FullName -File -Recurse -ErrorAction SilentlyContinue)
    if ($files.Count -eq 0) { continue }
    $bytes = ($files | Measure-Object -Property Length -Sum).Sum
    $mb = [math]::Round(($bytes / 1MB), 2)
    Write-Host ("  {0,-16} {1,5} file(s)   {2,8:N2} MB" -f $d.Name, $files.Count, $mb)
}
