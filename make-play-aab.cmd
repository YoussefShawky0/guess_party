@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool\make_play_aab.ps1" %*
set "result=%errorlevel%"
pause
exit /b %result%
