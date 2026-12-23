# Downloads Auto Sort

A tiny, dependency-free Windows automation that keeps your **Downloads** folder tidy.

It runs one hidden background watcher (a single PowerShell process, built into Windows — nothing to install) that checks your Downloads folder every 5 seconds and moves new files into category subfolders.

- No admin rights needed
- No console window / no flashing PowerShell windows
- No third-party software, no Python, no Node
- Works on Windows 10 / 11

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
- registers a scheduled task **Downloads Auto Sort** that starts the hidden watcher at every logon
- starts the watcher immediately (no reboot needed)

Want to also sort the files already sitting in Downloads right now? Add `-SortExisting`:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1 -SortExisting
```

> Tip: if Windows shows "downloaded from the internet" warnings, right-click the ZIP → **Properties** → tick **Unblock** → OK, then extract.

---

## Manual one-shot sort

Sort everything in Downloads right now, without the watcher:

```powershell
powershell -ExecutionPolicy Bypass -File "$env:LOCALAPPDATA\DownloadsAutoSort\app\Sort-Downloads.ps1"
```

---

## Logs

| What | Where |
|---|---|
| Every moved file | `%LOCALAPPDATA%\DownloadsAutoSort\sort.log` |
| Watcher start / stop | `%LOCALAPPDATA%\DownloadsAutoSort\watch.log` |

---

## Customize

All rules live in `Sort-Core.ps1` (installed copy: `%LOCALAPPDATA%\DownloadsAutoSort\app\Sort-Core.ps1`):

- **Add a file type** — add one line to `$Map`, e.g. `'.psd' = 'Design';`
- **Add a Bills keyword** — add to `$KeywordTokens`, e.g. `'statement'`
- **Watch a different folder** — change `$script:Root` (line 7), e.g. `Join-Path $env:USERPROFILE 'OneDrive\Downloads'`

After editing, restart the watcher (run `install.ps1` again, or sign out / sign in).

---

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

This stops the watcher, removes the scheduled task and deletes the installed app files. Your downloaded files stay where they are.

Add `-RemoveLogs` to also delete the log folder.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| "Running scripts is disabled on this system" | Use the `-ExecutionPolicy Bypass` form shown above |
| Nothing moves | Check `%LOCALAPPDATA%\DownloadsAutoSort\watch.log` — is the watcher running? Re-run `install.ps1` |
| Task doesn't start after login | Task Scheduler → **Downloads Auto Sort** → right-click **Run**; check the trigger is "At log on" |
| A file has no extension / unknown type | Add its extension to `$Map` in `Sort-Core.ps1` |
| File name contains bill/receipt but goes to Documents | Keyword must be a separate word: `my_receipt.pdf` ✅, `myreceipt.pdf` ❌ |
| Windows Defender / antivirus warning | It's a plain-text PowerShell script — open `Sort-Core.ps1` to review every line |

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

- `Sort-Core.ps1` — the sorting rules + move logic
- `Watch-Downloads.ps1` — loops every 5 s and calls the sort (single instance via mutex)
- `start-watcher.vbs` — launches the watcher with no visible window
- `Sort-Downloads.ps1` — one-shot sort
- `install.ps1` / `uninstall.ps1` — setup / cleanup (current user only)

---

## License

MIT — free to use, modify and share. See [LICENSE](LICENSE).
