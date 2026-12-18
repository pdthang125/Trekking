@echo off
title TrekGuard AI - Launch Emulator (Drive E:)
set ANDROID_AVD_HOME=E:\Android\avd
set GRADLE_USER_HOME=E:\Gradle
set ADB="C:\Users\MY ASUS\AppData\Local\Android\Sdk\platform-tools\adb.exe"
echo Kiem tra Android Emulator Pixel 7 API 36...
echo.
%ADB% -s emulator-5554 get-state >nul 2>&1
if errorlevel 1 (
    echo Emulator chua chay. Dang khoi dong voi Quick Boot...
    start "" "C:\Users\MY ASUS\AppData\Local\Android\Sdk\emulator\emulator.exe" -avd Pixel_7_API_36 -gpu host -memory 3072 -cores 4
) else (
    echo Emulator dang chay, se giu nguyen trang thai hien tai.
)
echo.
echo [OK] Cho may ao len man hinh chinh roi chay: run_demo.bat
echo.
pause
