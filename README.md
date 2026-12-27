# Downloads Auto Sort

[![CI](https://github.com/praveeneswaramoorthi/downloads-auto-sort/actions/workflows/ci.yml/badge.svg)](https://github.com/praveeneswaramoorthi/downloads-auto-sort/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/praveeneswaramoorthi/downloads-auto-sort?include_prereleases&sort=semver)](https://github.com/praveeneswaramoorthi/downloads-auto-sort/releases)
[![License](https://img.shields.io/github/license/praveeneswaramoorthi/downloads-auto-sort)](LICENSE)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux-blue)

A lightweight, dependency-free background utility that automatically organizes your **Downloads** folder by file type, keywords, size, and date — with multi-drive support, undo history, duplicate detection, and a built-in Settings UI.

---

## Table of Contents

- [Features](#features)
- [Quick Start](#quick-start)
- [Configuration](#configuration)
- [Daily Usage](#daily-usage)
- [Uninstall](#uninstall)
- [Troubleshooting](#troubleshooting)
- [Project Structure](#project-structure)
- [CI/CD](#cicd)
- [License](#license)

---

## Features

| Category | Capability |
|---|---|
| **Zero-dependency core** | Pure PowerShell (built into Windows; PowerShell 7+ on macOS & Linux) |
| **Smart sorting** | Extension rules, custom `keywordRules` (e.g. `resume` → `Career`), default `Bills` detection (`bill`, `invoice`, `receipt`), and size thresholds (`largeFileMB`) |
| **Multi-drive routing** | Store all sorted files on another drive (`destinationFolder`) or route each category to its own drive (`folderPaths`) |
| **Date organization** | Optional date-based subfolders (e.g. `yyyy-MM` → `Bills\2026-12\`) |
| **Safety first** | Skips in-progress downloads (`.crdownload`, `.part`, `.tmp`), locked files, and `ignorePatterns` wildcards; waits 8 seconds after last write |
| **Duplicate handling** | Safe rename (`file (1).ext`) by default, or optional SHA-256 hash check (`removeDuplicates`) to delete exact duplicates |
| **Undo support** | Restores the most recent sort batch back to Downloads — including renamed duplicates and cross-drive moves |
| **Settings UI** | Graphical editor for Windows (`Config.bat`) and macOS/Linux (`config.sh`) — no manual JSON editing required |
| **User experience** | Pause/Resume toggle, CLI status & category stats, optional Windows tray icon, and opt-in desktop notifications |
| **Maintenance** | Rotating logs (`logMaxKB`) and optional Recycle Bin retention helper (`retentionDays`) |

---

## Quick Start

### Windows

1. Download the latest release ZIP from [Releases](https://github.com/praveeneswaramoorthi/downloads-auto-sort/releases) and extract it.
2. Double-click **`Install.bat`**.

No administrator rights required. The watcher starts silently at sign-in and includes a self-healing 15-minute scheduled check.

### macOS & Linux

Requires **PowerShell 7+ (`pwsh`)**:
- **macOS:** `brew install powershell/tap/powershell`
- **Linux:** install `pwsh` from Microsoft's package repository

```bash
chmod +x install.sh uninstall.sh config.sh
./install.sh     # macOS: launchd agent | Linux: systemd --user service
```

---

## Configuration

### Settings UI (Recommended)

- **Windows:** double-click **`Config.bat`** (or choose **Settings (UI)...** from **`Tray.bat`**).
- **macOS / Linux:** run **`./config.sh`** (uses `python3` + `tkinter`, or falls back to opening `config.json` in your default editor).

### Config File Location

Settings are stored outside the repository so updates never overwrite your preferences:

| OS | Path |
|---|---|
| **Windows** | `%LOCALAPPDATA%\DownloadsAutoSort\config.json` |
| **macOS** | `~/Library/Application Support/DownloadsAutoSort/config.json` |
| **Linux** | `~/.local/share/DownloadsAutoSort/config.json` |

### Options Reference

| Key | Default | Description |
|---|---|---|
| `downloadsFolder` | `""` | Source folder to watch (auto-detected if empty) |
| `destinationFolder` | `""` | Default target folder for all sorted categories (uses `downloadsFolder` if empty) |
| `folderPaths` | `{}` | Per-category custom destination folders/drives |
| `keywordTokens` | `["bill", ...]` | Whole-word filename tokens routed to `Bills` |
| `keywordRules` | `{}` | Custom keyword-to-folder mappings (e.g. `{ "resume": "Career" }`) |
| `rules` | *(47 defaults)* | Extension-to-folder mappings |
| `ignorePatterns` | `[]` | Wildcard patterns to skip (e.g. `["*.iso", "keep_*"]`) |
| `largeFileMB` | `0` | Move files at or above this size (MB) to `largeFileFolder` (`0` = disabled) |
| `largeFileFolder` | `"Large Files"` | Target folder for oversized files |
| `organizeByDate` | `""` | Date subfolder format (e.g. `"yyyy-MM"`; empty = disabled) |
| `organizeByDateFolders` | `[]` | Restrict date subfolders to listed categories (empty = all) |
| `removeDuplicates` | `false` | Delete exact SHA-256 duplicates instead of renaming to `file (1).ext` |
| `notifyOnSort` | `false` | Show desktop notifications when files are sorted |
| `retentionDays` | `{}` | Retention policy in days per folder for `Invoke-RetentionCleanup` |
| `watchIntervalSeconds` | `5` | Watcher polling interval (minimum `2`) |
| `logMaxKB` | `1024` | Rotate `sort.log` / `watch.log` to `*.log.1` above this size |

### Multi-Drive Example

```json
{
  "downloadsFolder": "C:\\Users\\You\\Downloads",
  "destinationFolder": "D:\\SortedDownloads",
  "folderPaths": {
    "Photos": "E:\\MyPhotos",
    "Videos": "D:\\Movies"
  },
  "keywordRules": {
    "resume": "Career",
    "ticket": "Travel"
  },
  "ignorePatterns": ["*.iso", "keep_*"],
  "organizeByDate": "yyyy-MM",
  "removeDuplicates": true,
  "notifyOnSort": true
}
```

---

## Daily Usage

| Action | Windows | PowerShell / CLI |
|---|---|---|
| **Open Settings UI** | `Config.bat` | `./Config-UI.ps1` / `./config.sh` |
| **Sort now (with preview)** | `SortNow.bat` | `./Sort-Downloads.ps1 -DryRun` |
| **Undo last batch** | `Undo.bat` | `./Undo-Sort.ps1` |
| **Pause / Resume** | `Pause.bat` | `./Toggle-Pause.ps1` |
| **Status & stats** | `Status.bat` | `./Get-Status.ps1` |
| **System tray icon** | `Tray.bat` | `./Tray.ps1` |

---

## Uninstall

- **Windows:** double-click **`Uninstall.bat`** (or run `powershell -ExecutionPolicy Bypass -File .\uninstall.ps1`). Add `-RemoveLogs` to also delete config and logs.
- **macOS / Linux:** run `./uninstall.sh` (removes the `launchd` agent or `systemd --user` service; keeps config and logs).

Your downloaded and sorted files are never deleted during uninstall.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| Scripts disabled on Windows | Use `Install.bat` or `-ExecutionPolicy Bypass` |
| Nothing is moving | Run `Status.bat` to verify watcher is `RUNNING` and sorting is `ACTIVE` (not `PAUSED`) |
| Unknown file type stays put | Add the extension to `rules` in `config.json` |
| Keyword not matching | Keywords match whole words (`my_receipt.pdf` matches; `myreceipt.pdf` does not) |
| Custom destination not applied | Check `folderPaths` / `destinationFolder` paths in `Config.bat` or `config.json` |
| Check logs | Inspect `sort.log` and `watch.log` in your OS config folder |

---

## Project Structure

| File | Purpose |
|---|---|
| `Sort-Core.ps1` | Cross-platform sorting engine, config loader, duplicate hash check, log rotation |
| `Watch-Downloads.ps1` | Background watcher loop (single-instance mutex) |
| `start-watcher.vbs` | Hidden window launcher (Windows) |
| `Sort-Downloads.ps1` / `SortNow.bat` | One-shot sort and preview |
| `Undo-Sort.ps1` / `Undo.bat` | Restore the last sort batch |
| `Toggle-Pause.ps1` / `Pause.bat` | Pause / resume sorting |
| `Get-Status.ps1` / `Status.bat` | Watcher status and category statistics |
| `Tray.ps1` / `Tray.bat` | Optional Windows system tray icon |
| `Config-UI.ps1` / `Config.bat` | Windows Settings UI (WinForms) |
| `config_ui.py` / `config.sh` | Cross-platform Settings UI (Tkinter) for macOS & Linux |
| `config.example.json` | Template with all default rules and settings |
| `install.ps1` / `Install.bat` | Windows installer |
| `uninstall.ps1` / `Uninstall.bat` | Windows uninstaller |
| `install.sh` / `uninstall.sh` | macOS (`launchd`) & Linux (`systemd --user`) installers |

---

## CI/CD

- **CI ([ci.yml](.github/workflows/ci.yml))** — Validates `config.example.json`, parse-checks all PowerShell scripts, runs `PSScriptAnalyzer`, executes end-to-end smoke tests on Windows, and runs cross-platform checks on Ubuntu and macOS.
- **CD ([release.yml](.github/workflows/release.yml))** — Gated on CI; builds and verifies the release ZIP, generates a `.sha256` checksum, extracts release notes from [CHANGELOG.md](CHANGELOG.md), and publishes the GitHub Release on `v*` tags or manual `workflow_dispatch`.
- **Dependabot ([dependabot.yml](.github/dependabot.yml))** — Keeps GitHub Actions dependencies up to date weekly.

---

## License

MIT — free to use, modify, and distribute. See [LICENSE](LICENSE).
