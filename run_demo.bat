@echo off
title TrekGuard AI - Run Demo (Fast x64)
set ANDROID_AVD_HOME=E:\Android\avd
set GRADLE_USER_HOME=E:\Gradle
set ADB="C:\Users\MY ASUS\AppData\Local\Android\Sdk\platform-tools\adb.exe"
set APK_PATH=build\app\outputs\flutter-apk\app-debug.apk

echo [1/3] Kiem tra may ao Android...
%ADB% get-state 1>nul 2>nul
if errorlevel 1 (
    echo [INFO] Chua thay may ao dang chay. Dang khoi dong Pixel_7_API_36 tu o E:...
    del /F /Q "E:\Android\avd\Pixel_7_API_36.avd\*.lock" >nul 2>&1
    del /F /Q "E:\Android\avd\Pixel_7_API_36.avd\hardware-qemu.ini.lock" >nul 2>&1
    start "" "C:\Users\MY ASUS\AppData\Local\Android\Sdk\emulator\emulator.exe" -avd Pixel_7_API_36 -gpu host -memory 3072 -cores 4
    echo Cho may ao khoi dong...
    %ADB% wait-for-device
)

:wait_boot
for /f "delims=" %%i in ('%ADB% shell getprop sys.boot_completed 2^>nul') do set BOOT=%%i
if not "%BOOT%"=="1" (
    timeout /t 2 /nobreak >nul
    goto wait_boot
)

echo [2/3] Kiem tra dung luong /data tren may ao...
%ADB% shell df -h /data

cd /d D:\Baitaplon\Danentang\Trekking
if /I "%~1"=="rebuild" goto full_build
if not exist "%APK_PATH%" goto full_build

echo [3/3] Khoi chay nhanh tu APK da build (bo qua Gradle, ho tro Hot Reload r/R)...
echo       (Neu ban vua sua file pubspec/Android/native, chay: .\run_demo.bat rebuild)
flutter run -d emulator-5554 --use-application-binary=%APK_PATH% --dart-define-from-file=.env
goto end

:full_build
echo [3/3] Dang build moi va chay TrekGuard AI tren may ao...
flutter run -d emulator-5554 --dart-define-from-file=.env

:end
pause
