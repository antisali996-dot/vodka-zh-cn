@echo off
setlocal
set "PWSH=pwsh"
where pwsh >nul 2>nul
if errorlevel 1 (
    if exist "%USERPROFILE%\.dsh\profiles\desktop\node_modules\@dsh-ops\pwsh-win32-x64\bin\pwsh.exe" (
        set "PWSH=%USERPROFILE%\.dsh\profiles\desktop\node_modules\@dsh-ops\pwsh-win32-x64\bin\pwsh.exe"
    )
)
"%PWSH%" -NoProfile -File "%~dp0scripts\device-maintain.ps1" -Rollback
if errorlevel 1 pause
