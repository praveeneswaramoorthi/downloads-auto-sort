# Optional lightweight Windows system tray icon for Downloads Auto Sort.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

. "$PSScriptRoot\Sort-Core.ps1"

$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = [System.Drawing.SystemIcons]::Application
$notify.Text = $script:AppName
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip

$miSort = $menu.Items.Add('Sort Now')
$miSort.Add_Click({
    $n = Invoke-DownloadsSort -Force
    $notify.BalloonTipTitle = $script:AppName
    $notify.BalloonTipText = "Sorted $n file(s)."
    $notify.ShowBalloonTip(2500)
})

$miUndo = $menu.Items.Add('Undo Last Sort')
$miUndo.Add_Click({
    & "$PSScriptRoot\Undo-Sort.ps1" | Out-Null
    $notify.BalloonTipTitle = $script:AppName
    $notify.BalloonTipText = 'Undid the last sort batch.'
    $notify.ShowBalloonTip(2500)
})

$miPause = $menu.Items.Add($(if (Test-SortPaused) { 'Resume Sorting' } else { 'Pause Sorting' }))
$miPause.Add_Click({
    & "$PSScriptRoot\Toggle-Pause.ps1" | Out-Null
    $miPause.Text = if (Test-SortPaused) { 'Resume Sorting' } else { 'Pause Sorting' }
})

$menu.Items.Add('-') | Out-Null

$miConfigUI = $menu.Items.Add('Settings (UI)...')
$miConfigUI.Add_Click({
    Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$PSScriptRoot\Config-UI.ps1`"")
})

$miConfig = $menu.Items.Add('Open Config (JSON)')
$miConfig.Add_Click({
    if (-not (Test-Path -LiteralPath $script:ConfigPath)) {
        Copy-Item -LiteralPath "$PSScriptRoot\config.example.json" -Destination $script:ConfigPath -ErrorAction SilentlyContinue
    }
    Start-Process notepad.exe -ArgumentList $script:ConfigPath
})

$miLog = $menu.Items.Add('Open Log')
$miLog.Add_Click({
    if (Test-Path -LiteralPath $script:Log) {
        Start-Process notepad.exe -ArgumentList $script:Log
    }
})

$menu.Items.Add('-') | Out-Null

$miExit = $menu.Items.Add('Exit')
$miExit.Add_Click({
    $notify.Visible = $false
    $notify.Dispose()
    [System.Windows.Forms.Application]::Exit()
})

$notify.ContextMenuStrip = $menu
[System.Windows.Forms.Application]::Run()
