# One-shot sort: run this manually any time
#   Sort-Downloads.ps1            -> move files now
#   Sort-Downloads.ps1 -DryRun    -> only show what would be moved (nothing changes)
param(
    [switch]$DryRun
)

. "$PSScriptRoot\Sort-Core.ps1"

if ($DryRun) {
    $n = Invoke-DownloadsSort -DryRun
    if ($n -eq 0) {
        Write-Output 'Nothing to sort.'
    } else {
        Write-Output ("{0} file(s) would be moved. Nothing was changed." -f $n)
    }
} else {
    $n = Invoke-DownloadsSort
    if ($n -eq 0) {
        Write-Output 'Nothing to sort.'
    } else {
        Write-Output ("Sorted {0} file(s)." -f $n)
    }
}
