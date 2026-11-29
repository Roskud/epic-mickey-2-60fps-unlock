@echo off
setlocal
chcp 65001 >nul
title Disney Epic Mickey 2 - Restore 30 FPS
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0patcher.ps1" -Restore %*
set "rc=%errorlevel%"
echo.
pause
exit /b %rc%
