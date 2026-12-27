#!/usr/bin/env python3
"""Cross-platform Settings UI for Downloads Auto Sort (macOS, Linux, Windows)."""

import json
import os
import sys
import tkinter as tk
from pathlib import Path
from tkinter import filedialog, messagebox


def get_config_path() -> Path:
    if sys.platform == "win32":
        base = Path(os.environ.get("LOCALAPPDATA", Path.home() / "AppData/Local"))
    elif sys.platform == "darwin":
        base = Path.home() / "Library/Application Support"
    else:
        base = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local/share"))
    return base / "DownloadsAutoSort" / "config.json"


CATEGORIES = ["Photos", "Videos", "Documents", "Music", "Audio", "Installers"]


def main() -> None:
    cfg_path = get_config_path()
    example_path = Path(__file__).resolve().parent / "config.example.json"

    cfg = {}
    if cfg_path.exists():
        try:
            cfg = json.loads(cfg_path.read_text(encoding="utf-8"))
        except Exception:
            cfg = {}
    elif example_path.exists():
        try:
            cfg = json.loads(example_path.read_text(encoding="utf-8"))
        except Exception:
            cfg = {}

    root = tk.Tk()
    root.title("Downloads Auto Sort - Settings")
    root.resizable(False, False)

    pad = {"padx": 8, "pady": 4}
    row = 0

    def add_folder_row(label: str, initial: str) -> tk.StringVar:
        nonlocal row
        tk.Label(root, text=label, anchor="w", width=26).grid(row=row, column=0, sticky="w", **pad)
        var = tk.StringVar(value=initial)
        tk.Entry(root, textvariable=var, width=42).grid(row=row, column=1, sticky="we", **pad)

        def browse() -> None:
            chosen = filedialog.askdirectory(initialdir=var.get() or str(Path.home()))
            if chosen:
                var.set(chosen)

        tk.Button(root, text="Browse...", command=browse, width=10).grid(row=row, column=2, **pad)
        row += 1
        return var

    def add_text_row(label: str, initial: str) -> tk.StringVar:
        nonlocal row
        tk.Label(root, text=label, anchor="w", width=26).grid(row=row, column=0, sticky="w", **pad)
        var = tk.StringVar(value=initial)
        tk.Entry(root, textvariable=var, width=42).grid(row=row, column=1, columnspan=2, sticky="we", **pad)
        row += 1
        return var

    v_downloads = add_folder_row("Downloads Folder", str(cfg.get("downloadsFolder", "")))
    v_dest = add_folder_row("Default Destination", str(cfg.get("destinationFolder", "")))

    tk.Label(
        root,
        text="Per-Category Custom Folders (leave blank to use Default Destination):",
        font=("TkDefaultFont", 9, "bold"),
        anchor="w",
    ).grid(row=row, column=0, columnspan=3, sticky="w", padx=8, pady=(10, 2))
    row += 1

    existing_fp = cfg.get("folderPaths") if isinstance(cfg.get("folderPaths"), dict) else {}
    v_fp = {cat: add_folder_row(f"  {cat}", str(existing_fp.get(cat, ""))) for cat in CATEGORIES}

    kw = cfg.get("keywordTokens") or ["bill", "bills", "invoice", "invoices", "receipt", "receipts"]
    ig = cfg.get("ignorePatterns") or []
    v_keywords = add_text_row("Bills Keywords (comma)", ", ".join(str(x) for x in kw))
    v_ignore = add_text_row("Ignore Patterns (comma)", ", ".join(str(x) for x in ig))
    v_date = add_text_row("Date Subfolder (e.g. yyyy-MM)", str(cfg.get("organizeByDate", "")))
    v_large_mb = add_text_row("Large File Threshold (MB)", str(cfg.get("largeFileMB", 0)))
    v_interval = add_text_row("Watch Interval (sec)", str(cfg.get("watchIntervalSeconds", 5)))

    v_dup = tk.BooleanVar(value=bool(cfg.get("removeDuplicates", False)))
    tk.Checkbutton(
        root, text="Remove exact duplicate files (SHA-256 hash check)", variable=v_dup
    ).grid(row=row, column=1, columnspan=2, sticky="w", **pad)
    row += 1

    v_notify = tk.BooleanVar(value=bool(cfg.get("notifyOnSort", False)))
    tk.Checkbutton(
        root, text="Show notification when files are sorted", variable=v_notify
    ).grid(row=row, column=1, columnspan=2, sticky="w", **pad)
    row += 1

    def save() -> None:
        cfg["downloadsFolder"] = v_downloads.get().strip()
        cfg["destinationFolder"] = v_dest.get().strip()

        new_fp = {k: v for k, v in existing_fp.items() if k not in CATEGORIES and v}
        for cat, var in v_fp.items():
            val = var.get().strip()
            if val:
                new_fp[cat] = val
        cfg["folderPaths"] = new_fp

        cfg["keywordTokens"] = [x.strip() for x in v_keywords.get().split(",") if x.strip()]
        cfg["ignorePatterns"] = [x.strip() for x in v_ignore.get().split(",") if x.strip()]
        cfg["organizeByDate"] = v_date.get().strip()

        try:
            cfg["largeFileMB"] = float(v_large_mb.get().strip() or 0)
        except ValueError:
            cfg["largeFileMB"] = 0

        try:
            sec = int(v_interval.get().strip() or 5)
        except ValueError:
            sec = 5
        cfg["watchIntervalSeconds"] = max(2, sec)

        cfg["removeDuplicates"] = bool(v_dup.get())
        cfg["notifyOnSort"] = bool(v_notify.get())

        cfg_path.parent.mkdir(parents=True, exist_ok=True)
        cfg_path.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
        messagebox.showinfo("Downloads Auto Sort", f"Settings saved to:\n{cfg_path}")
        root.destroy()

    btn_frame = tk.Frame(root)
    btn_frame.grid(row=row, column=0, columnspan=3, sticky="e", padx=8, pady=12)
    tk.Button(btn_frame, text="Save", command=save, width=10).pack(side="left", padx=4)
    tk.Button(btn_frame, text="Cancel", command=root.destroy, width=10).pack(side="left")

    root.mainloop()


if __name__ == "__main__":
    main()
