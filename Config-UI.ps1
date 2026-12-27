# Simple WinForms GUI to edit config.json for Downloads Auto Sort.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

. "$PSScriptRoot\Sort-Core.ps1"

# Load existing config (or fall back to config.example.json)
$cfgObj = $null
if (Test-Path -LiteralPath $script:ConfigPath) {
    try { $cfgObj = Get-Content -LiteralPath $script:ConfigPath -Raw | ConvertFrom-Json } catch { }
}
if (-not $cfgObj -and (Test-Path -LiteralPath "$PSScriptRoot\config.example.json")) {
    try { $cfgObj = Get-Content -LiteralPath "$PSScriptRoot\config.example.json" -Raw | ConvertFrom-Json } catch { }
}
if (-not $cfgObj) { $cfgObj = [pscustomobject]@{} }

function Get-CfgValue {
    param([string]$Name, $Default = '')
    $prop = $cfgObj.PSObject.Properties[$Name]
    if ($prop -and $null -ne $prop.Value) { return $prop.Value }
    return $Default
}

function Set-CfgValue {
    param([string]$Name, $Value)
    if ($cfgObj.PSObject.Properties[$Name]) {
        $cfgObj.$Name = $Value
    } else {
        $cfgObj | Add-Member -NotePropertyName $Name -NotePropertyValue $Value
    }
}

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Downloads Auto Sort - Settings'
$form.Size = New-Object System.Drawing.Size(600, 640)
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font('Segoe UI', 9)

$y = 14
function Add-FolderRow {
    param([string]$LabelText, [string]$Value)
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $LabelText
    $lbl.Location = New-Object System.Drawing.Point(16, ($script:y + 3))
    $lbl.Size = New-Object System.Drawing.Size(150, 22)
    $form.Controls.Add($lbl)

    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Text = [string]$Value
    $tb.Location = New-Object System.Drawing.Point(170, $script:y)
    $tb.Size = New-Object System.Drawing.Size(320, 24)
    $form.Controls.Add($tb)

    $btn = New-Object System.Windows.Forms.Button
    $btn.Text = 'Browse...'
    $btn.Location = New-Object System.Drawing.Point(496, ($script:y - 1))
    $btn.Size = New-Object System.Drawing.Size(78, 25)
    $btn.Add_Click({
        $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
        if ($tb.Text -and (Test-Path -LiteralPath $tb.Text)) { $dlg.SelectedPath = $tb.Text }
        if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $tb.Text = $dlg.SelectedPath
        }
    }.GetNewClosure())
    $form.Controls.Add($btn)

    $script:y += 30
    return $tb
}

function Add-TextRow {
    param([string]$LabelText, [string]$Value)
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Text = $LabelText
    $lbl.Location = New-Object System.Drawing.Point(16, ($script:y + 3))
    $lbl.Size = New-Object System.Drawing.Size(150, 22)
    $form.Controls.Add($lbl)

    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Text = [string]$Value
    $tb.Location = New-Object System.Drawing.Point(170, $script:y)
    $tb.Size = New-Object System.Drawing.Size(404, 24)
    $form.Controls.Add($tb)

    $script:y += 30
    return $tb
}

# Folders
$tbDownloads = Add-FolderRow -LabelText 'Downloads Folder' -Value (Get-CfgValue 'downloadsFolder' '')
$tbDest      = Add-FolderRow -LabelText 'Default Destination' -Value (Get-CfgValue 'destinationFolder' '')

# Per-category folder paths
$fpExisting = Get-CfgValue 'folderPaths' $null
$fpGroup = New-Object System.Windows.Forms.Label
$fpGroup.Text = 'Per-Category Custom Folders (optional — leave blank to use Default Destination):'
$fpGroup.Font = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
$fpGroup.Location = New-Object System.Drawing.Point(16, ($y + 4))
$fpGroup.Size = New-Object System.Drawing.Size(560, 22)
$form.Controls.Add($fpGroup)
$y += 26

$fpBoxes = @{}
foreach ($cat in 'Photos', 'Videos', 'Documents', 'Music', 'Audio', 'Installers') {
    $val = ''
    if ($fpExisting -and $fpExisting.PSObject.Properties[$cat]) {
        $val = [string]$fpExisting.$cat
    }
    $fpBoxes[$cat] = Add-FolderRow -LabelText "  $cat" -Value $val
}

$y += 6
$keywordsVal = @(Get-CfgValue 'keywordTokens' @('bill', 'bills', 'invoice', 'invoices', 'receipt', 'receipts')) -join ', '
$ignoreVal   = @(Get-CfgValue 'ignorePatterns' @()) -join ', '
$tbKeywords  = Add-TextRow -LabelText 'Bills Keywords' -Value $keywordsVal
$tbIgnore    = Add-TextRow -LabelText 'Ignore Patterns' -Value $ignoreVal
$tbDateFmt   = Add-TextRow -LabelText 'Date Subfolder (e.g. yyyy-MM)' -Value (Get-CfgValue 'organizeByDate' '')
$tbLargeMB   = Add-TextRow -LabelText 'Large File Threshold (MB)' -Value (Get-CfgValue 'largeFileMB' 0)
$tbInterval  = Add-TextRow -LabelText 'Watch Interval (sec)' -Value (Get-CfgValue 'watchIntervalSeconds' 5)

$cbDup = New-Object System.Windows.Forms.CheckBox
$cbDup.Text = 'Remove exact duplicate files (SHA-256 hash check)'
$cbDup.Checked = [bool](Get-CfgValue 'removeDuplicates' $false)
$cbDup.Location = New-Object System.Drawing.Point(170, $y)
$cbDup.Size = New-Object System.Drawing.Size(380, 24)
$form.Controls.Add($cbDup)
$y += 26

$cbNotify = New-Object System.Windows.Forms.CheckBox
$cbNotify.Text = 'Show notification when files are sorted'
$cbNotify.Checked = [bool](Get-CfgValue 'notifyOnSort' $false)
$cbNotify.Location = New-Object System.Drawing.Point(170, $y)
$cbNotify.Size = New-Object System.Drawing.Size(380, 24)
$form.Controls.Add($cbNotify)
$y += 38

$btnSave = New-Object System.Windows.Forms.Button
$btnSave.Text = 'Save'
$btnSave.Location = New-Object System.Drawing.Point(390, $y)
$btnSave.Size = New-Object System.Drawing.Size(88, 30)
$btnSave.Add_Click({
    Set-CfgValue 'downloadsFolder'   $tbDownloads.Text.Trim()
    Set-CfgValue 'destinationFolder' $tbDest.Text.Trim()

    $newFP = [ordered]@{}
    if ($fpExisting) {
        foreach ($p in $fpExisting.PSObject.Properties) {
            if (-not $fpBoxes.ContainsKey($p.Name) -and $p.Value) {
                $newFP[$p.Name] = [string]$p.Value
            }
        }
    }
    foreach ($cat in $fpBoxes.Keys) {
        $v = $fpBoxes[$cat].Text.Trim()
        if ($v) { $newFP[$cat] = $v }
    }
    Set-CfgValue 'folderPaths' ([pscustomobject]$newFP)

    $kw = @($tbKeywords.Text -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $ig = @($tbIgnore.Text   -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    Set-CfgValue 'keywordTokens'  $kw
    Set-CfgValue 'ignorePatterns' $ig
    Set-CfgValue 'organizeByDate' $tbDateFmt.Text.Trim()

    $mb = 0; [double]::TryParse($tbLargeMB.Text.Trim(), [ref]$mb) | Out-Null
    Set-CfgValue 'largeFileMB' $mb

    $sec = 5; [int]::TryParse($tbInterval.Text.Trim(), [ref]$sec) | Out-Null
    if ($sec -lt 2) { $sec = 2 }
    Set-CfgValue 'watchIntervalSeconds' $sec

    Set-CfgValue 'removeDuplicates' ([bool]$cbDup.Checked)
    Set-CfgValue 'notifyOnSort'     ([bool]$cbNotify.Checked)

    New-Item -ItemType Directory -Path (Split-Path -Parent $script:ConfigPath) -Force | Out-Null
    $cfgObj | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $script:ConfigPath -Encoding UTF8

    [System.Windows.Forms.MessageBox]::Show(
        "Settings saved to:`n$script:ConfigPath",
        'Downloads Auto Sort',
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null
    $form.Close()
})
$form.Controls.Add($btnSave)

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Text = 'Cancel'
$btnCancel.Location = New-Object System.Drawing.Point(486, $y)
$btnCancel.Size = New-Object System.Drawing.Size(88, 30)
$btnCancel.Add_Click({ $form.Close() })
$form.Controls.Add($btnCancel)

[void]$form.ShowDialog()
