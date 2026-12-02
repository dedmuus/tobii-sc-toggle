@echo off
rem Double-click to uninstall. Asks for administrator rights.
title Tobii Star Citizen Toggle - Uninstall
net session >nul 2>&1 || (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" -Uninstall
echo.
pause
