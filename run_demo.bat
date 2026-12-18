@echo off
setlocal
cd /d "%~dp0"
call flutter run -t lib/demo/main.dart %*
exit /b %ERRORLEVEL%
