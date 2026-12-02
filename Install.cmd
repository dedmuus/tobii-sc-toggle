@echo off
rem Double-click to install. Asks for administrator rights.
title Tobii Star Citizen Toggle - Install
net session >nul 2>&1 || (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" && (
    explorer.exe "%ProgramData%\Microsoft\Windows\Start Menu\Programs\StartUp\Tobii Game Toggle Tray.lnk"
    explorer.exe "%ProgramData%\Microsoft\Windows\Start Menu\Programs\Tobii Game Toggle.lnk"
)
echo.
pause
