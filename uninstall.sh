#!/usr/bin/env bash
set -euo pipefail

# Uninstaller for Downloads Auto Sort on macOS (launchd) and Linux (systemd --user).
OS="$(uname -s)"

if [ "$OS" = "Darwin" ]; then
  PLIST="$HOME/Library/LaunchAgents/com.downloads-auto-sort.watcher.plist"
  if [ -f "$PLIST" ]; then
    launchctl unload "$PLIST" >/dev/null 2>&1 || true
    rm -f "$PLIST"
  fi
  echo "Removed launchd agent for Downloads Auto Sort."
  echo "Your config and logs remain in: $HOME/Library/Application Support/DownloadsAutoSort"

elif [ "$OS" = "Linux" ]; then
  UNIT_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/downloads-auto-sort.service"
  if [ -f "$UNIT_FILE" ]; then
    systemctl --user disable --now downloads-auto-sort.service >/dev/null 2>&1 || true
    rm -f "$UNIT_FILE"
    systemctl --user daemon-reload >/dev/null 2>&1 || true
  fi
  echo "Removed systemd user service for Downloads Auto Sort."
  echo "Your config and logs remain in: ${XDG_DATA_HOME:-$HOME/.local/share}/DownloadsAutoSort"
else
  echo "Unsupported OS: $OS"
  exit 1
fi
