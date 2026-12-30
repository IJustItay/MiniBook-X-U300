@echo off
setlocal
if /i "%~1"=="Specialize" goto :run
if /i "%~1"=="FirstLogon" goto :run
exit /b 1
:run
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -ExecutionPolicy RemoteSigned -File "%~dp0Setup.ps1" -Phase %1 >>"%~dp0Bootstrap.log" 2>&1
if errorlevel 1 echo Check the %1 step in Bootstrap.log.>>"%~dp0Setup.log"
exit /b 0
