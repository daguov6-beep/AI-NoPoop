@echo off
chcp 65001 >nul
title AI-NoPoop - AI 禁止拉屎
where pwsh >nul 2>&1
if %errorlevel%==0 (
    pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0ai_nopoop.ps1"
) else (
    powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0ai_nopoop.ps1"
)
pause
