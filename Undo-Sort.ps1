# Undo the most recent sort batch: moves files from their category folders back to Downloads.
# By default every move logged within 120 seconds of the last move counts as one batch.
#
#   Undo-Sort.ps1                 -> undo the last batch
#   Undo-Sort.ps1 -WithinSeconds 600   -> undo a wider time window
#
param(
    [int]$WithinSeconds = 120
)

. "$PSScriptRoot\Sort-Core.ps1"

if (-not (Test-Path -LiteralPath $script:Log)) {
    Write-Host 'No sort log found - nothing to undo.'
    exit
}

$lines = @(Get-Content -LiteralPath $script:Log)
$rx = '^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2})\t([^\t]+)\t(.+)$'

$entries = @()
for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match $rx) {
        $entries += [pscustomobject]@{
            Index  = $i
            Time   = [datetime]::ParseExact($Matches[1], 'yyyy-MM-dd HH:mm:ss', $null)
            Folder = $Matches[2]
            Name   = $Matches[3]
        }
    }
}

if ($entries.Count -eq 0) {
    Write-Host 'No undo-able moves in the log.'
    exit
}

$last  = $entries[-1].Time
$batch = @($entries | Where-Object { ($last - $_.Time).TotalSeconds -le $WithinSeconds })

Write-Host ("Undo window: last {0} second(s) - {1} file(s)" -f $WithinSeconds, $batch.Count)

$restored  = 0
$skipped   = 0
$removeIdx = @{}

foreach ($e in $batch) {
    $removeIdx[$e.Index] = $true

    $from = Join-Path (Resolve-CategoryPath -Folder $e.Folder) $e.Name
    if (-not (Test-Path -LiteralPath $from)) {
        Write-Host ("SKIP (not found): {0}\{1}" -f $e.Folder, $e.Name)
        $skipped++
        continue
    }

    $to = Join-Path $script:Root $e.Name
    if (Test-Path -LiteralPath $to) {
        $base = [System.IO.Path]::GetFileNameWithoutExtension($e.Name)
        $ext  = [System.IO.Path]::GetExtension($e.Name)
        $n = 0
        do {
            $suffix = if ($n -eq 0) { ' (restored)' } else { " (restored $n)" }
            $to = Join-Path $script:Root ("{0}{1}{2}" -f $base, $suffix, $ext)
            $n++
        } while (Test-Path -LiteralPath $to)
    }

    try {
        Move-Item -LiteralPath $from -Destination $to -ErrorAction Stop
        Write-Host ("RESTORED: {0}\{1}  ->  {2}" -f $e.Folder, $e.Name, (Split-Path -Leaf $to))
        $restored++
    } catch {
        Write-Host ("SKIP (could not move): {0}\{1}" -f $e.Folder, $e.Name)
        $skipped++
    }
}

# Remove the undone entries from the log so the next undo moves further back
$keep = @()
for ($i = 0; $i -lt $lines.Count; $i++) {
    if (-not $removeIdx.ContainsKey($i)) { $keep += $lines[$i] }
}
if ($keep.Count -eq 0) {
    Set-Content -LiteralPath $script:Log -Value @()
} else {
    Set-Content -LiteralPath $script:Log -Value $keep
}

Write-Host ("Undo done: {0} restored, {1} skipped." -f $restored, $skipped)
