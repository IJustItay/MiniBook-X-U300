@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NoLogo -ExecutionPolicy RemoteSigned -File "%~dp0Update.ps1"
set "rc=%ERRORLEVEL%"
pause
exit /b %rc%
