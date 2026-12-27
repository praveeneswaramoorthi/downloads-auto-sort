# Toggle pause/resume for Downloads Auto Sort watcher.
. "$PSScriptRoot\Sort-Core.ps1"

if (Test-Path -LiteralPath $script:PauseFlag) {
    Remove-Item -LiteralPath $script:PauseFlag -Force
    Write-Host 'Downloads Auto Sort: RESUMED'
} else {
    Set-Content -LiteralPath $script:PauseFlag -Value (Get-Date -Format 'o')
    Write-Host 'Downloads Auto Sort: PAUSED'
}
