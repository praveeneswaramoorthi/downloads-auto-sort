#!/usr/bin/env bash
set -euo pipefail

# Cross-platform installer for Downloads Auto Sort on macOS (launchd) and Linux (systemd --user).
# Requires PowerShell 7+ (pwsh):
#   macOS : brew install powershell/tap/powershell
#   Linux : https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-linux

if ! command -v pwsh >/dev/null 2>&1; then
  echo "ERROR: 'pwsh' (PowerShell 7+) is required."
  echo "  macOS: brew install powershell/tap/powershell"
  echo "  Linux: https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-linux"
  exit 1
fi

PWSH_BIN="$(command -v pwsh)"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"

if [ "$OS" = "Darwin" ]; then
  DATA_DIR="$HOME/Library/Application Support/DownloadsAutoSort"
  PLIST="$HOME/Library/LaunchAgents/com.downloads-auto-sort.watcher.plist"
  mkdir -p "$DATA_DIR" "$(dirname "$PLIST")"

  cp -f "$SCRIPT_DIR"/*.ps1 "$DATA_DIR/"
  [ -f "$DATA_DIR/config.json" ] || cp -f "$SCRIPT_DIR/config.example.json" "$DATA_DIR/config.json"

  cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.downloads-auto-sort.watcher</string>
  <key>ProgramArguments</key>
  <array>
    <string>${PWSH_BIN}</string>
    <string>-NoProfile</string>
    <string>-File</string>
    <string>${DATA_DIR}/Watch-Downloads.ps1</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <true/>
  <key>StandardOutPath</key>
  <string>${DATA_DIR}/watch.log</string>
  <key>StandardErrorPath</key>
  <string>${DATA_DIR}/watch.log</string>
</dict>
</plist>
EOF

  launchctl unload "$PLIST" >/dev/null 2>&1 || true
  launchctl load "$PLIST"
  echo "Installed and started Downloads Auto Sort via launchd."
  echo "Config: $DATA_DIR/config.json"

elif [ "$OS" = "Linux" ]; then
  DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/DownloadsAutoSort"
  UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
  UNIT_FILE="$UNIT_DIR/downloads-auto-sort.service"
  mkdir -p "$DATA_DIR" "$UNIT_DIR"

  cp -f "$SCRIPT_DIR"/*.ps1 "$DATA_DIR/"
  [ -f "$DATA_DIR/config.json" ] || cp -f "$SCRIPT_DIR/config.example.json" "$DATA_DIR/config.json"

  cat > "$UNIT_FILE" <<EOF
[Unit]
Description=Downloads Auto Sort background watcher
After=default.target

[Service]
Type=simple
ExecStart=${PWSH_BIN} -NoProfile -File "${DATA_DIR}/Watch-Downloads.ps1"
Restart=always
RestartSec=10

[Install]
WantedBy=default.target
EOF

  systemctl --user daemon-reload
  systemctl --user enable --now downloads-auto-sort.service
  echo "Installed and started Downloads Auto Sort via systemd --user."
  echo "Config: $DATA_DIR/config.json"
else
  echo "Unsupported OS: $OS"
  exit 1
fi
