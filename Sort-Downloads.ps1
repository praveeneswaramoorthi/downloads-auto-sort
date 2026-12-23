# One-shot sort: run this manually any time
. "$PSScriptRoot\Sort-Core.ps1"

$n = Invoke-DownloadsSort
if ($n -eq 0) { Write-Output 'Nothing to sort.' } else { Write-Output ("Sorted {0} file(s)." -f $n) }
