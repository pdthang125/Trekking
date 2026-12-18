@echo off
title TrekGuard AI - Launch Emulator
echo Dang khoi dong Android Emulator Pixel 7 API 36...
echo.
taskkill /IM emulator.exe /F >nul 2>&1
timeout /t 2 /nobreak >nul
del /F /Q "%USERPROFILE%\.android\avd\Pixel_7_API_36.avd\*.lock" >nul 2>&1
del /F /Q "%USERPROFILE%\.android\avd\Pixel_7_API_36.avd\hardware-qemu.ini.lock" >nul 2>&1
start "" "C:\Users\MY ASUS\AppData\Local\Android\Sdk\emulator\emulator.exe" -avd Pixel_7_API_36 -no-snapshot-load -gpu auto -memory 2048 -cores 4
echo.
echo [OK] Emulator dang khoi dong. Cho 15-20 giay...
echo Sau khi emulator hien thi, chay: flutter run
echo.
pause
