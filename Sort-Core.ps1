# Shared sorting logic for Downloads Auto Sort
# Used by Sort-Downloads.ps1 (one-shot), Undo-Sort.ps1, Watch-Downloads.ps1, Tray.ps1, and Status.
# Users normally don't need to edit this file - put your customizations in
# %LOCALAPPDATA%\DownloadsAutoSort\config.json (see config.example.json).

$ErrorActionPreference = 'SilentlyContinue'

$script:IsWin = ($env:OS -eq 'Windows_NT') -or ($null -ne $IsWindows -and $IsWindows)
$script:IsMac = ($null -ne $IsMacOS -and $IsMacOS)
$script:AppName = 'Downloads Auto Sort'

if ($script:IsWin -and $env:LOCALAPPDATA) {
    $script:DataDir = Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort'
} elseif ($script:IsMac) {
    $script:DataDir = Join-Path $HOME 'Library/Application Support/DownloadsAutoSort'
} else {
    $xdg = if ($env:XDG_DATA_HOME) { $env:XDG_DATA_HOME } else { Join-Path $HOME '.local/share' }
    $script:DataDir = Join-Path $xdg 'DownloadsAutoSort'
}

$script:LogDir     = $script:DataDir
$script:Log        = Join-Path $script:DataDir 'sort.log'
$script:WatchLog   = Join-Path $script:DataDir 'watch.log'
$script:ConfigPath = Join-Path $script:DataDir 'config.json'
$script:PauseFlag  = Join-Path $script:DataDir 'paused.flag'
New-Item -ItemType Directory -Path $script:DataDir -Force | Out-Null

function Get-DefaultDownloadsPath {
    # Respect a Downloads folder that the user moved on Windows (e.g. to D: or OneDrive)
    if ($script:IsWin) {
        try {
            $shell = New-Object -ComObject Shell.Application
            $p = $shell.NameSpace('shell:Downloads').Self.Path
            if ($p -and (Test-Path -LiteralPath $p)) { return $p }
        } catch { }
        return (Join-Path $env:USERPROFILE 'Downloads')
    }
    return (Join-Path $HOME 'Downloads')
}

$script:Root = Get-DefaultDownloadsPath
$script:DestRoot = $script:Root

# If a file NAME contains one of these words (as a separate word), it goes to the Bills folder.
$script:KeywordTokens = @('bill', 'bills', 'invoice', 'invoices', 'receipt', 'receipts')

# Custom keyword -> folder mapping (config.json "keywordRules", e.g. { "resume": "Career" })
$script:KeywordRules = @{}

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
$script:IgnorePatterns        = @()
$script:FolderPaths           = @{}
$script:LargeFileMB           = 0
$script:LargeFileFolder       = 'Large Files'
$script:OrganizeByDate        = ''
$script:OrganizeByDateFolders = @()
$script:RemoveDuplicates      = $false
$script:NotifyOnSort          = $false
$script:RetentionDays         = @{}
$script:LogMaxKB              = 1024   # rotate sort.log / watch.log after this size
$script:IntervalSeconds       = 5      # how often the watcher checks Downloads

# ---- optional user config (config.json) ----
if (Test-Path -LiteralPath $script:ConfigPath) {
    try {
        $cfg = Get-Content -LiteralPath $script:ConfigPath -Raw | ConvertFrom-Json

        if ($cfg.downloadsFolder) {
            $custom = [Environment]::ExpandEnvironmentVariables([string]$cfg.downloadsFolder)
            if (Test-Path -LiteralPath $custom) { $script:Root = $custom }
        }
        $script:DestRoot = $script:Root
        if ($cfg.destinationFolder) {
            $customDest = [Environment]::ExpandEnvironmentVariables([string]$cfg.destinationFolder)
            if ($customDest) { $script:DestRoot = $customDest }
        }
        if ($cfg.folderPaths) {
            foreach ($p in $cfg.folderPaths.PSObject.Properties) {
                $fp = [Environment]::ExpandEnvironmentVariables([string]$p.Value)
                if ($fp) { $script:FolderPaths[[string]$p.Name] = $fp }
            }
        }
        if ($null -ne $cfg.keywordTokens) {
            $script:KeywordTokens = @($cfg.keywordTokens | ForEach-Object { ([string]$_).ToLower() })
        }
        if ($cfg.keywordRules) {
            foreach ($p in $cfg.keywordRules.PSObject.Properties) {
                $script:KeywordRules[$p.Name.ToLower()] = [string]$p.Value
            }
        }
        if ($cfg.rules) {
            foreach ($p in $cfg.rules.PSObject.Properties) {
                $ext = $p.Name.ToLower()
                if (-not $ext.StartsWith('.')) { $ext = '.' + $ext }
                $script:Map[$ext] = [string]$p.Value
            }
        }
        if ($null -ne $cfg.ignorePatterns) {
            $script:IgnorePatterns = @($cfg.ignorePatterns | ForEach-Object { [string]$_ } | Where-Object { $_ })
        }
        if ($null -ne $cfg.largeFileMB) {
            $mb = [double]$cfg.largeFileMB
            if ($mb -ge 0) { $script:LargeFileMB = $mb }
        }
        if ($cfg.largeFileFolder) {
            $script:LargeFileFolder = [string]$cfg.largeFileFolder
        }
        if ($null -ne $cfg.organizeByDate) {
            $script:OrganizeByDate = [string]$cfg.organizeByDate
        }
        if ($null -ne $cfg.organizeByDateFolders) {
            $script:OrganizeByDateFolders = @($cfg.organizeByDateFolders | ForEach-Object { [string]$_ } | Where-Object { $_ })
        }
        if ($null -ne $cfg.removeDuplicates) {
            $script:RemoveDuplicates = [bool]$cfg.removeDuplicates
        }
        if ($null -ne $cfg.notifyOnSort) {
            $script:NotifyOnSort = [bool]$cfg.notifyOnSort
        }
        if ($cfg.retentionDays) {
            foreach ($p in $cfg.retentionDays.PSObject.Properties) {
                $days = [int]$p.Value
                if ($days -gt 0) { $script:RetentionDays[[string]$p.Name] = $days }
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

function Test-SortPaused {
    return (Test-Path -LiteralPath $script:PauseFlag)
}

function Send-SortNotification {
    param([string]$Message)

    if (-not $script:NotifyOnSort -or -not $Message) { return }
    try {
        if ($script:IsWin) {
            Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
            Add-Type -AssemblyName System.Drawing -ErrorAction Stop
            $icon = New-Object System.Windows.Forms.NotifyIcon
            $icon.Icon = [System.Drawing.SystemIcons]::Information
            $icon.Visible = $true
            $icon.BalloonTipTitle = $script:AppName
            $icon.BalloonTipText = $Message
            $icon.ShowBalloonTip(3000)
            Start-Sleep -Milliseconds 300
            $icon.Dispose()
        } elseif ($script:IsMac) {
            $safe = $Message.Replace('"', '\"')
            & osascript -e "display notification `"$safe`" with title `"$script:AppName`"" 2>$null
        } elseif (Get-Command notify-send -ErrorAction SilentlyContinue) {
            & notify-send $script:AppName $Message 2>$null
        }
    } catch { }
}

function Resolve-CategoryPath {
    param([string]$Folder)

    if (-not $Folder) { return $script:DestRoot }
    # Split off optional date subfolder (e.g. "Photos\2026-12" -> "Photos", "2026-12")
    $parts = $Folder -split '[\\/]', 2
    $category = $parts[0]
    $sub = if ($parts.Count -gt 1) { $parts[1] } else { '' }

    $base = $null
    if ($script:FolderPaths.ContainsKey($category)) {
        $base = $script:FolderPaths[$category]
    } else {
        $base = Join-Path $script:DestRoot $category
    }

    if ($sub) { return (Join-Path $base $sub) }
    return $base
}

function Invoke-RetentionCleanup {
    if ($script:RetentionDays.Count -eq 0) { return 0 }
    $removed = 0
    $now = Get-Date
    foreach ($folder in $script:RetentionDays.Keys) {
        $days = $script:RetentionDays[$folder]
        $dir = Resolve-CategoryPath -Folder $folder
        if (-not (Test-Path -LiteralPath $dir)) { continue }
        Get-ChildItem -LiteralPath $dir -File -Recurse | ForEach-Object {
            if (($now - $_.LastWriteTime).TotalDays -ge $days) {
                try {
                    Add-Type -AssemblyName Microsoft.VisualBasic -ErrorAction Stop
                    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile(
                        $_.FullName,
                        [Microsoft.VisualBasic.FileIO.UIOption]::OnlyErrorDialogs,
                        [Microsoft.VisualBasic.FileIO.RecycleOption]::SendToRecycleBin
                    )
                    $removed++
                } catch { }
            }
        }
    }
    return $removed
}

function Invoke-DownloadsSort {
    param(
        [switch]$DryRun,
        [switch]$Force
    )

    if (-not $Force -and (Test-SortPaused)) {
        if ($DryRun) { Write-Host 'Sorting is paused (remove paused.flag or run Pause.bat).' }
        return 0
    }

    $now = Get-Date
    $count = 0

    Get-ChildItem -LiteralPath $script:Root -File | ForEach-Object {
        $f = $_

        if ($script:SkipExt -contains $f.Extension.ToLower()) { return }
        if (($now - $f.LastWriteTime).TotalSeconds -lt 8) { return }   # still downloading

        # ignorePatterns wildcard check
        if ($script:IgnorePatterns.Count -gt 0) {
            foreach ($pat in $script:IgnorePatterns) {
                if ($f.Name -like $pat) { return }
            }
        }

        # skip files that are open / locked
        try {
            $fs = [System.IO.File]::Open($f.FullName, 'Open', 'ReadWrite', 'None')
            $fs.Close()
        } catch { return }

        $folder = $null
        $tokens = [regex]::Split($f.BaseName.ToLower(), '[^a-z0-9]+')

        # 1. Custom keyword -> folder rules
        if ($script:KeywordRules.Count -gt 0) {
            foreach ($t in $tokens) {
                if ($script:KeywordRules.ContainsKey($t)) {
                    $folder = $script:KeywordRules[$t]
                    break
                }
            }
        }

        # 2. Default Bills keyword tokens
        if (-not $folder -and ($tokens | Where-Object { $script:KeywordTokens -contains $_ })) {
            $folder = 'Bills'
        }

        # 3. Size-based rule for large files
        if (-not $folder -and $script:LargeFileMB -gt 0 -and ($f.Length / 1MB) -ge $script:LargeFileMB) {
            $folder = $script:LargeFileFolder
        }

        # 4. Extension mapping
        if (-not $folder) { $folder = $script:Map[$f.Extension.ToLower()] }
        if (-not $folder) { return }   # unknown type -> leave it alone

        # Optional date subfolder (e.g. Bills\2026-12)
        if ($script:OrganizeByDate) {
            $applyDate = ($script:OrganizeByDateFolders.Count -eq 0) -or ($script:OrganizeByDateFolders -contains $folder)
            if ($applyDate) {
                $datePart = $f.LastWriteTime.ToString($script:OrganizeByDate)
                if ($datePart) { $folder = Join-Path $folder $datePart }
            }
        }

        $destDir = Resolve-CategoryPath -Folder $folder
        $target  = Join-Path $destDir $f.Name

        # Optional SHA-256 duplicate detection
        if ($script:RemoveDuplicates -and (Test-Path -LiteralPath $target)) {
            try {
                $srcHash = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256 -ErrorAction Stop).Hash
                $dstHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256 -ErrorAction Stop).Hash
                if ($srcHash -and $srcHash -eq $dstHash) {
                    if ($DryRun) {
                        Write-Host ("WOULD DELETE DUPLICATE: {0}  (matches {1}\)" -f $f.Name, $folder)
                    } else {
                        Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop
                    }
                    $count++
                    return
                }
            } catch { }
        }

        if ($DryRun) {
            Write-Host ("WOULD MOVE: {0}  ->  {1}\" -f $f.Name, $folder)
            $count++
            return
        }

        New-Item -ItemType Directory -Path $destDir -Force | Out-Null

        if (Test-Path -LiteralPath $target) {
            $base = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
            $i = 1
            do {
                $target = Join-Path $destDir ("{0} ({1}){2}" -f $base, $i, $f.Extension)
                $i++
            } while (Test-Path -LiteralPath $target)
        }

        try {
            $destName = Split-Path -Leaf $target
            Move-Item -LiteralPath $f.FullName -Destination $target -ErrorAction Stop
            # TSV log: timestamp <TAB> folder <TAB> actual file name (used by Undo-Sort.ps1)
            Write-LogLine -Path $script:Log -Line ("{0}`t{1}`t{2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $folder, $destName)
            $count++
        } catch { }
    }

    if (-not $DryRun -and $count -gt 0) {
        $label = if ($count -eq 1) { 'file' } else { 'files' }
        Send-SortNotification -Message "Sorted $count $label in Downloads."
    }

    return $count
}
