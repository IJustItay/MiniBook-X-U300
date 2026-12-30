@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NoLogo -ExecutionPolicy RemoteSigned -File "%~dp0BootCheck.ps1" -NoPause
set "rc=%ERRORLEVEL%"
pause
exit /b %rc%
