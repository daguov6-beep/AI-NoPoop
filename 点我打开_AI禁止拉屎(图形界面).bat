@echo off
chcp 65001 >nul
start "" powershell.exe -STA -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0ai_nopoop_gui.ps1"
