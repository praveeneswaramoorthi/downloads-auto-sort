# Downloads Auto Sort

[![ci](https://github.com/praveeneswaramoorthi/downloads-auto-sort/actions/workflows/ci.yml/badge.svg)](https://github.com/praveeneswaramoorthi/downloads-auto-sort/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/praveeneswaramoorthi/downloads-auto-sort?include_prereleases&sort=semver)](https://github.com/praveeneswaramoorthi/downloads-auto-sort/releases)
[![license](https://img.shields.io/github/license/praveeneswaramoorthi/downloads-auto-sort)](LICENSE)
![platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-blue)

A tiny, dependency-free Windows automation that keeps your **Downloads** folder tidy.

It runs one hidden background watcher (a single PowerShell process, built into Windows — nothing to install) that checks your Downloads folder every 5 seconds and moves new files into category subfolders.

- No admin rights needed
- No console window / no flashing PowerShell windows
- No third-party software, no Python, no Node
- Works on Windows 10 / 11
- Respects a Downloads folder you moved to another drive / OneDrive
- Undo support, preview mode, JSON config, self-healing watcher

---

## What it does

| File type / name | Folder |
|---|---|
| Name contains `bill`, `invoice` or `receipt` (as a separate word) | `Bills` |
| `.jpg .jpeg .png .gif .bmp .webp .heic .svg` | `Photos` |
| `.pdf .doc .docx .txt .md .rtf .odt` | `Documents` |
| `.xls .xlsx .xlsm .csv` | `Excel` |
| `.ppt .pptx .pptm` | `PPT` |
| `.mp4 .mkv .mov .avi .webm` | `Videos` |
| `.mp3 .wav .m4a .aac` | `Audio` |
| `.zip .rar .7z .tar .gz` | `Archives` |
| `.exe .msi .msix` | `Installers` |
| `.apk` | `Apps` |
| `.py .js .html .css .json .sql .ipynb` | `Code` |

Unknown file types are left alone in `Downloads`. Folders are never touched.

### Safety rules

- **8 second wait** — a file that was just written is skipped until it is stable
- **In-progress downloads ignored** — `.crdownload`, `.part`, `.partial`, `.tmp`, `.download`
- **Locked / open files skipped**
- **No overwrites** — if `report.pdf` already exists, the new one becomes `report (1).pdf`
- **Folders & files in subfolders are never touched**
- **Undo** — every move is logged; `Undo.bat` puts the last batch back

### Example

```
WOULD MOVE: invoice_amazon.pdf  ->  Bills\
WOULD MOVE: screenshot_2026.png  ->  Photos\
WOULD MOVE: notes.pdf  ->  Documents\
WOULD MOVE: timetable.xlsx  ->  Excel\
```

---

## Install

Everything installs with **one command** — you do not have to set up files one by one.

### Option 1 — Double-click (easiest)

Download / extract the ZIP, then double-click **`Install.bat`**. Done.

### Option 2 — Single command from the extracted folder

Open PowerShell in this folder and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

### Option 3 — Single command, straight from GitHub (no download step)

Open **PowerShell** (Win + X → Terminal) and paste this one line:

```powershell
$z="$env:TEMP\das.zip"; $d="$env:TEMP\das"; iwr "https://github.com/praveeneswaramoorthi/downloads-auto-sort/archive/refs/heads/main.zip" -OutFile $z; Expand-Archive $z $d -Force; powershell -NoProfile -ExecutionPolicy Bypass -File "$d\downloads-auto-sort-main\install.ps1"
```

That single line downloads the repo, extracts it and installs everything.

### What the installer does

- copies the app to `%LOCALAPPDATA%\DownloadsAutoSort\app`
- creates a default config at `%LOCALAPPDATA%\DownloadsAutoSort\config.json` (your edits are kept on re-install)
- registers a scheduled task **Downloads Auto Sort** that starts the hidden watcher at every logon
- the same task also "pokes" the watcher every 15 minutes, so if it ever crashed it starts again by itself
- starts the watcher immediately (no reboot needed)

Want to also sort the files already sitting in Downloads right now? Add `-SortExisting`:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -SortExisting
```

> Tip: if Windows shows "downloaded from the internet" warnings, right-click the ZIP → **Properties** → tick **Unblock** → OK, then extract.

---

## Sort now (preview first)

Double-click **`SortNow.bat`** — it first shows what *would* move, asks `Y/N`, then moves.

Or from PowerShell (installed copy):

```powershell
# preview only - nothing changes
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\DownloadsAutoSort\app\Sort-Downloads.ps1" -DryRun

# sort now
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\DownloadsAutoSort\app\Sort-Downloads.ps1"
```

---

## Undo last sort

Double-click **`Undo.bat`** — it moves the files from the last sort batch back to Downloads (if a name is already taken it becomes `name (restored).pdf`).

Or from PowerShell:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\DownloadsAutoSort\app\Undo-Sort.ps1"
```

A "batch" = every move logged within 120 seconds of the last move. Use `-WithinSeconds 600` for a wider window.

---

## Logs

| What | Where |
|---|---|
| Every moved file (tab-separated: time, folder, file) | `%LOCALAPPDATA%\DownloadsAutoSort\sort.log` |
| Watcher start / stop | `%LOCALAPPDATA%\DownloadsAutoSort\watch.log` |

Logs rotate automatically: when a log is bigger than 1 MB it becomes `sort.log.1`, `watch.log.1`.

---

## Configuration (`config.json`)

Installed at `%LOCALAPPDATA%\DownloadsAutoSort\config.json` — edit it with Notepad, then restart the watcher (run `Install.bat` again, or sign out / sign in):

```json
{
  "downloadsFolder": "",
  "keywordTokens": ["bill", "bills", "invoice", "invoices", "receipt", "receipts"],
  "rules": {
    ".psd": "Design",
    ".pdf": "Documents"
  },
  "watchIntervalSeconds": 5,
  "logMaxKB": 1024
}
```

| Key | Meaning |
|---|---|
| `downloadsFolder` | Empty = use your real Downloads folder (even if moved to D: / OneDrive). Or set a full path like `D:\\Downloads` |
| `keywordTokens` | File names containing these words go to `Bills` (must be a separate word: `my_receipt.pdf` ✅, `myreceipt.pdf` ❌) |
| `rules` | Extension → folder. Add new ones (`.psd` → `Design`) or change existing ones |
| `watchIntervalSeconds` | How often the watcher checks (default 5, minimum 2) |
| `logMaxKB` | Rotate logs after this many KB (default 1024) |

The full default rules are in [`config.example.json`](config.example.json). No config file? The built-in defaults are used.

---

## New & Advanced Features

### Settings UI (No JSON Editing Needed)
- **Windows:** double-click **`Config.bat`** (or open **Settings (UI)...** from **`Tray.bat`**).
- **macOS / Linux:** run `chmod +x config.sh && ./config.sh` (uses `python3` + `tkinter`, or opens `config.json` in your editor as a fallback).

Config file location:
- **Windows:** `%LOCALAPPDATA%\DownloadsAutoSort\config.json`
- **macOS:** `~/Library/Application Support/DownloadsAutoSort/config.json`
- **Linux:** `~/.local/share/DownloadsAutoSort/config.json`

### Multi-Drive & Smarter Rules (`config.json`)
- **`destinationFolder`** — store all sorted files on another drive/folder (e.g., `"D:\\SortedDownloads"`).
- **`folderPaths`** — route each category to its own drive/folder (e.g., `{ "Photos": "E:\\MyPhotos", "Videos": "D:\\Movies" }`).
- **`keywordRules`** — map custom keywords to any folder (e.g., `{ "resume": "Career", "ticket": "Travel" }`).
- **`ignorePatterns`** — skip matching filenames/wildcards (e.g., `["*.iso", "keep_*"]`).
- **`largeFileMB` / `largeFileFolder`** — move files above a size threshold to a dedicated folder.
- **`organizeByDate` / `organizeByDateFolders`** — optional date subfolders (e.g., `"yyyy-MM"` → `Bills\2026-12\`).
- **`removeDuplicates`** — optional SHA-256 hash check to delete exact duplicate downloads instead of creating `file (1).ext`.
- **`notifyOnSort`** — opt-in desktop notifications (Windows balloon, macOS `osascript`, Linux `notify-send`).
- **`retentionDays`** — optional Recycle Bin cleanup rule via `Invoke-RetentionCleanup` (e.g., `{ "Installers": 30 }`).

### Extra Utilities
- **`Pause.bat` / `Toggle-Pause.ps1`** — temporarily pause/resume sorting without uninstalling.
- **`Status.bat` / `Get-Status.ps1`** — shows watcher status, paused state, source/destination paths, and file counts/sizes per category.
- **`Tray.bat` / `Tray.ps1`** — optional Windows system tray icon (*Sort Now*, *Undo Last Sort*, *Pause/Resume*, *Settings (UI)*, *Open Config*, *Open Log*).

---

## Linux & macOS Install

Requires **PowerShell 7+ (`pwsh`)**:
- **macOS:** `brew install powershell/tap/powershell`
- **Linux:** install `pwsh` from Microsoft's package repository

```bash
chmod +x install.sh uninstall.sh config.sh
./install.sh     # macOS: launchd agent | Linux: systemd --user service
./config.sh      # open Settings UI
./uninstall.sh   # remove service (keeps config & logs)
```

---

## Uninstall

Double-click **`Uninstall.bat`** (or from PowerShell: `powershell -ExecutionPolicy Bypass -File .\uninstall.ps1`).

This stops the watcher, removes the scheduled task and deletes the installed app files. Your downloaded files stay where they are.

Add `-RemoveLogs` to also delete `config.json`, logs and the `%LOCALAPPDATA%\DownloadsAutoSort` folder.

To only pause the automation temporarily:

```powershell
Disable-ScheduledTask -TaskName "Downloads Auto Sort"
# resume later
Enable-ScheduledTask -TaskName "Downloads Auto Sort"
```

---

## Troubleshooting

| Problem | Fix |
|---|---|
| "Running scripts is disabled on this system" | Use `Install.bat` or the `-ExecutionPolicy Bypass` form shown above |
| Nothing moves | Check `%LOCALAPPDATA%\DownloadsAutoSort\watch.log` — is the watcher running? Re-run `Install.bat` |
| Task doesn't start after login | Task Scheduler → **Downloads Auto Sort** → right-click **Run**; check triggers are "At log on" + repeat 15 min |
| A file has no extension / unknown type | Add its extension to `rules` in `config.json` |
| File name contains bill/receipt but goes to Documents | Keyword must be a separate word: `my_receipt.pdf` ✅, `myreceipt.pdf` ❌ |
| Downloads folder was moved to D: / OneDrive | Nothing to do — detected automatically. Still wrong? Set `downloadsFolder` in `config.json` |
| Want to change a rule | Edit `config.json` (no code editing needed), then re-run `Install.bat` |
| Windows Defender / antivirus warning | It's plain-text PowerShell — open `Sort-Core.ps1` to review every line |

---

## How it works

```
Downloads\                         (watched root)
├── Bills\          ← name has bill / invoice / receipt
├── Photos\         ← images
├── Documents\      ← pdf, docx, txt ...
├── Excel\          ← xls, xlsx, csv
├── PPT\            ← ppt, pptx
├── Videos\         ← mp4, mkv ...
├── Audio\          ← mp3, wav ...
├── Archives\       ← zip, rar, 7z ...
├── Installers\     ← exe, msi
├── Apps\           ← apk
└── Code\           ← py, js, html ...
```

| File | Purpose |
|---|---|
| `Sort-Core.ps1` | Cross-platform sorting rules, config loading, duplicate hash check, log rotation |
| `Watch-Downloads.ps1` | Loops every few seconds and calls the sort (single instance via mutex) |
| `start-watcher.vbs` | Launches the watcher with no visible window (Windows) |
| `Sort-Downloads.ps1` | One-shot sort (`-DryRun` for preview) |
| `Undo-Sort.ps1` | Undo the last sort batch (including renamed duplicates and custom drives) |
| `Toggle-Pause.ps1` / `Pause.bat` | Pause / resume sorting temporarily |
| `Get-Status.ps1` / `Status.bat` | Show watcher status and category stats |
| `Tray.ps1` / `Tray.bat` | Optional Windows system tray icon |
| `Config-UI.ps1` / `Config.bat` | Windows Settings GUI (WinForms) |
| `config_ui.py` / `config.sh` | Cross-platform Settings GUI (Tkinter) for macOS & Linux |
| `SortNow.bat` / `Undo.bat` | Double-click helpers (Windows) |
| `config.example.json` | Template with all default rules and options |
| `install.ps1` / `Install.bat` | Windows setup (current user only) |
| `uninstall.ps1` / `Uninstall.bat` | Windows cleanup |
| `install.sh` / `uninstall.sh` | macOS (`launchd`) & Linux (`systemd --user`) setup and cleanup |
| `.github/workflows/ci.yml` | CI: config validation, `PSScriptAnalyzer`, smoke tests, Linux/macOS checks |
| `.github/workflows/release.yml` | CD: gated release zip + SHA-256 checksum + changelog notes |

---

## License

MIT — free to use, modify and share. See [LICENSE](LICENSE).
