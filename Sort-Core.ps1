# Shared sorting logic for Downloads Auto Sort
# Used by Sort-Downloads.ps1 (one-shot) and Watch-Downloads.ps1 (background watcher).

$ErrorActionPreference = 'SilentlyContinue'

# Folder to watch (default: your Downloads folder)
$script:Root   = Join-Path $env:USERPROFILE 'Downloads'
$script:LogDir = Join-Path $env:LOCALAPPDATA 'DownloadsAutoSort'
$script:Log    = Join-Path $script:LogDir 'sort.log'
New-Item -ItemType Directory -Path $script:LogDir -Force | Out-Null

# If a file NAME contains one of these words (as a separate word), it goes to the Bills folder.
# Example: BSNL_bill_nov.pdf, Receipt-2026.pdf, amazon-invoice.pdf
$script:KeywordTokens = @('bill', 'bills', 'invoice', 'invoices', 'receipt', 'receipts')

# Extension -> target folder. Add or change your own rules here.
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

function Invoke-DownloadsSort {
    $now = Get-Date
    $moved = 0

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
            Add-Content -LiteralPath $script:Log -Value ("{0}  {1} -> {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $f.Name, $folder)
            $moved++
        } catch { }
    }

    return $moved
}
