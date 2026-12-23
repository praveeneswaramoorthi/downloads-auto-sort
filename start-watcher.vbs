' Starts the Downloads watcher with no visible window (no console flash)
' Works from any folder: it runs Watch-Downloads.ps1 next to this file.
Set fso = CreateObject("Scripting.FileSystemObject")
dir = fso.GetParentFolderName(WScript.ScriptFullName)
Set sh = CreateObject("WScript.Shell")
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & dir & "\Watch-Downloads.ps1""", 0, False
