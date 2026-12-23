@echo off
title Downloads Auto Sort - Undo last sort
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Undo-Sort.ps1"
echo.
pause
