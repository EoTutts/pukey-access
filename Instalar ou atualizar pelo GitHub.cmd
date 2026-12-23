@echo off
setlocal
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update.ps1" %*
set "update_result=%errorlevel%"
pause
exit /b %update_result%
