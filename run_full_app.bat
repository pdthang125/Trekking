@echo off
setlocal
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run_full_app.ps1" %*
exit /b %ERRORLEVEL%
