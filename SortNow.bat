@echo off
title Downloads Auto Sort - Sort now
echo Preview of what will be moved from Downloads:
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Sort-Downloads.ps1" -DryRun
echo.
choice /C YN /M "Move these files now"
if errorlevel 2 (
    echo Cancelled. Nothing was moved.
    pause
    exit /b
)
echo.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Sort-Downloads.ps1"
echo.
pause
