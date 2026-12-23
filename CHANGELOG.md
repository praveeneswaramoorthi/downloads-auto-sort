# Changelog

All notable changes to Downloads Auto Sort are documented here.

## [1.1.0] - 2026-12-23

### Added
- `config.json` support: customize `downloadsFolder`, `keywordTokens`, extension `rules`, `watchIntervalSeconds` and `logMaxKB` without editing code. A default config is created on install (`config.example.json`).
- **Undo last sort** — `Undo.bat` / `Undo-Sort.ps1` restores the most recent batch from its category folders back to Downloads.
- **Sort now with preview** — `SortNow.bat` shows what would move and asks before moving; `Sort-Downloads.ps1 -DryRun` for preview only.
- Self-healing watcher — scheduled task also runs every 15 minutes; the watcher's single-instance mutex makes this a no-op when it is already alive, and restarts it if it crashed.
- Log rotation — `sort.log` / `watch.log` rotate to `*.log.1` after 1 MB.
- GitHub Actions release workflow (`v*` tags build and attach the release ZIP).
- `CHANGELOG.md` and issue template.

### Changed
- Downloads folder is now resolved through the Windows known folder (`shell:Downloads`), so moved Downloads folders (other drive / OneDrive) work automatically.
- `sort.log` entries are now tab-separated (`time<TAB>folder<TAB>file`) so Undo can parse them reliably.

## [1.0.0] - 2026-12-23

### Added
- Initial release.
- Hidden background watcher that sorts new files in Downloads into category folders (Photos, Documents, Excel, PPT, Videos, Audio, Archives, Installers, Apps, Code, Bills).
- Name-based `Bills` rule (`bill`, `invoice`, `receipt`).
- Safety: 8s stability wait, in-progress extension skip, locked-file skip, no overwrite (adds `(1)`).
- `Install.bat` / `install.ps1` (scheduled task at logon, no admin), `Uninstall.bat` / `uninstall.ps1`.
- One-line install straight from GitHub.
