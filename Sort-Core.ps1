# Shared sorting logic for Downloads Auto Sort
# Used by Sort-Downloads.ps1 (one-shot), Undo-Sort.ps1 and Watch-Downloads.ps1 (background watcher).
# Users normally don't need to edit this file - put your customizations in
# %LOCALAPPDATA%\DownloadsAutoSort\config.json (see config.example.json).

$ErrorActionPreference = 'SilentlyContinue'

$script:AppName    = 'Downloads Auto Sort'
$script:DataDir    = Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort'
$script:LogDir     = $script:DataDir
$script:Log        = Join-Path $script:DataDir 'sort.log'
$script:WatchLog   = Join-Path $script:DataDir 'watch.log'
$script:ConfigPath = Join-Path $script:DataDir 'config.json'
New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null

function Get-DefaultDownloadsPath {
    # Respect a Downloads folder that the user moved (e.g. to D: or OneDrive)
    try {
        $shell = New-Object -ComObject Shell.Application
        $p = $shell.NameSpace('shell:Downloads').Self.Path
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    } catch { }
    return (Join-Path $env:USERPROFILE 'Downloads')
}

$script:Root = Get-DefaultDownloadsPath

# If a file NAME contains one of these words (as a separate word), it goes to the Bills folder.
# Example: BSNL_bill_nov.pdf, Receipt-2026.pdf, amazon-invoice.pdf
$script:KeywordTokens = @('bill', 'bills', 'invoice', 'invoices', 'receipt', 'receipts')

# Extension -> target folder (defaults; config.json "rules" adds/overrides entries).
$script:Map = @{
    '.jpg'  = 'Photos';   '.jpeg' = 'Photos';  '.png'  = 'Photos';  '.gif' = 'Photos'
    '.bmp'  = 'Photos';   '.webp' = 'Photos';  '.heic' = 'Photos';  '.svg' = 'Photos'

    '.pdf'  = 'Documents'; '.doc' = 'Documents'; '.docx' = 'Documents'; '.txt' = 'Documents'
    '.md'   = 'Documents'; '.rtf' = 'Documents'; '.odt'  = 'Documents'

    '.xls'  = 'Excel';    '.xlsx' = 'Excel';    '.xlsm' = 'Excel';    '.csv' = 'Excel'

    '.ppt'  = 'PPT';      '.pptx' = 'PPT';      '.pptm' = 'PPT'

    '.mp4'  = 'Videos';   '.mkv'  = 'Videos';   '.mov'  = 'Videos'
    '.avi'  = 'Videos';   '.webm' = 'Videos'

    '.mp3'  = 'Audio';    '.wav'  = 'Audio';    '.m4a'  = 'Audio';    '.aac' = 'Audio'

    '.zip'  = 'Archives'; '.rar'  = 'Archives'; '.7z'   = 'Archives'
    '.tar'  = 'Archives'; '.gz'   = 'Archives'

    '.exe'  = 'Installers'; '.msi' = 'Installers'; '.msix' = 'Installers'

    '.apk'  = 'Apps'

    '.py'   = 'Code';     '.js'   = 'Code';     '.html' = 'Code';     '.css' = 'Code'
    '.json' = 'Code';     '.sql'  = 'Code';     '.ipynb' = 'Code'
}

# Files with these extensions are never touched (in-progress downloads).
$script:SkipExt = @('.crdownload', '.part', '.partial', '.tmp', '.download')

# Settings that can be changed in config.json
$script:LogMaxKB        = 1024   # rotate sort.log / watch.log after this size
$script:IntervalSeconds = 5      # how often the watcher checks Downloads

# ---- optional user config (config.json) ----
if (Test-Path -LiteralPath $script:ConfigPath) {
    try {
        $cfg = Get-Content -LiteralPath $script:ConfigPath -Raw | ConvertFrom-Json

        if ($cfg.downloadsFolder) {
            $custom = [Environment]::ExpandEnvironmentVariables([string]$cfg.downloadsFolder)
            if (Test-Path -LiteralPath $custom) { $script:Root = $custom }
        }
        if ($null -ne $cfg.keywordTokens) {
            $script:KeywordTokens = @($cfg.keywordTokens | ForEach-Object { ([string]$_).ToLower() })
        }
        if ($cfg.rules) {
            foreach ($p in $cfg.rules.PSObject.Properties) {
                $ext = $p.Name.ToLower()
                if (-not $ext.StartsWith('.')) { $ext = '.' + $ext }
                $script:Map[$ext] = [string]$p.Value
            }
        }
        if ($cfg.watchIntervalSeconds) {
            $s = [int]$cfg.watchIntervalSeconds
            if ($s -ge 2) { $script:IntervalSeconds = $s }
        }
        if ($cfg.logMaxKB) {
            $k = [int]$cfg.logMaxKB
            if ($k -ge 16) { $script:LogMaxKB = $k }
        }
    } catch { }
}

function Write-LogLine {
    param([string]$Path, [string]$Line)

    # rotate when the log gets too big (old log is kept as <name>.1)
    if ($Path -and (Test-Path -LiteralPath $Path)) {
        $len = (Get-Item -LiteralPath $Path).Length
        if ($len -gt ($script:LogMaxKB * 1024)) {
            $bak = "$Path.1"
            if (Test-Path -LiteralPath $bak) { Remove-Item -LiteralPath $bak -Force }
            Move-Item -LiteralPath $Path -Destination $bak -Force
        }
    }
    Add-Content -LiteralPath $Path -Value $Line
}

function Invoke-DownloadsSort {
    param(
        [switch]$DryRun
    )

    $now = Get-Date
    $count = 0

    Get-ChildItem -LiteralPath $script:Root -File | ForEach-Object {
        $f = $_

        if ($script:SkipExt -contains $f.Extension.ToLower()) { return }
        if (($now - $f.LastWriteTime).TotalSeconds -lt 8) { return }   # still downloading

        # skip files that are open / locked
        try {
            $fs = [System.IO.File]::Open($f.FullName, 'Open', 'ReadWrite', 'None')
            $fs.Close()
        } catch { return }

        $folder = $null
        $tokens = [regex]::Split($f.BaseName.ToLower(), '[^a-z0-9]+')
        if ($tokens | Where-Object { $script:KeywordTokens -contains $_ }) { $folder = 'Bills' }
        if (-not $folder) { $folder = $script:Map[$f.Extension.ToLower()] }
        if (-not $folder) { return }   # unknown type -> leave it alone

        if ($DryRun) {
            Write-Host ("WOULD MOVE: {0}  ->  {1}\" -f $f.Name, $folder)
            $count++
            return
        }

        $destDir = Join-Path $script:Root $folder
        New-Item -ItemType Directory -Path $destDir -Force | Out-Null

        $target = Join-Path $destDir $f.Name
        if (Test-Path -LiteralPath $target) {
            $base = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
            $i = 1
            do {
                $target = Join-Path $destDir ("{0} ({1}){2}" -f $base, $i, $f.Extension)
                $i++
            } while (Test-Path -LiteralPath $target)
        }

        try {
            Move-Item -LiteralPath $f.FullName -Destination $target -ErrorAction Stop
            # TSV log: timestamp <TAB> folder <TAB> file name  (used by Undo-Sort.ps1)
            Write-LogLine -Path $script:Log -Line ("{0}`t{1}`t{2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $folder, $f.Name)
            $count++
        } catch { }
    }

    return $count
}
