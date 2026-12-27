#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if command -v python3 >/dev/null 2>&1 && python3 -c "import tkinter" >/dev/null 2>&1; then
  exec python3 "$SCRIPT_DIR/config_ui.py"
fi

OS="$(uname -s)"
if [ "$OS" = "Darwin" ]; then
  CFG="$HOME/Library/Application Support/DownloadsAutoSort/config.json"
  mkdir -p "$(dirname "$CFG")"
  [ -f "$CFG" ] || cp -f "$SCRIPT_DIR/config.example.json" "$CFG"
  exec open -t "$CFG"
else
  CFG="${XDG_DATA_HOME:-$HOME/.local/share}/DownloadsAutoSort/config.json"
  mkdir -p "$(dirname "$CFG")"
  [ -f "$CFG" ] || cp -f "$SCRIPT_DIR/config.example.json" "$CFG"
  exec "${EDITOR:-xdg-open}" "$CFG"
fi
