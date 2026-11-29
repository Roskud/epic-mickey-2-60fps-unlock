@echo off
setlocal
chcp 65001 >nul
title Disney Epic Mickey 2 - 60 FPS Fix
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0patcher.ps1" %*
set "rc=%errorlevel%"
echo.
pause
exit /b %rc%
