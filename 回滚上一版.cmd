@echo off
pwsh -NoProfile -File "%~dp0scripts\device-maintain.ps1" -Rollback
if errorlevel 1 pause
