@echo off
setlocal
title TrekGuard AI - Run Demo
set "ANDROID_AVD_HOME=E:\Android\avd"
set "ANDROID_SDK_ROOT=C:\Users\MY ASUS\AppData\Local\Android\Sdk"
set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
set "GRADLE_USER_HOME=E:\Gradle"
set "ADB=%ANDROID_SDK_ROOT%\platform-tools\adb.exe"
set "EMULATOR=%ANDROID_SDK_ROOT%\emulator\emulator.exe"
set "AVD_NAME=Pixel_7_API_36"
set "SERIAL=emulator-5554"
set "APK_PATH=build\app\outputs\flutter-apk\app-debug.apk"
set "STATE_FILE=%TEMP%\trekguard_emulator_state.txt"

cd /d D:\Baitaplon\Danentang\Trekking
if errorlevel 1 (
    echo [ERROR] Could not enter the Trekking project folder.
    goto failed
)
if not exist "%ADB%" (
    echo [ERROR] ADB not found: "%ADB%"
    goto failed
)
if not exist "%EMULATOR%" (
    echo [ERROR] Emulator executable not found: "%EMULATOR%"
    goto failed
)

echo [1/3] Starting ADB and checking emulator...
"%ADB%" start-server
if errorlevel 1 (
    echo [ERROR] ADB server could not start. Close stale adb.exe processes and retry.
    goto failed
)
call :device_ready
if "%DEVICE_READY%"=="1" goto wait_boot

tasklist /FI "IMAGENAME eq emulator.exe" /NH | find /I "emulator.exe" >nul
if not errorlevel 1 (
    echo An emulator process is already running. Waiting for it to connect...
) else (
    if not exist "%ANDROID_AVD_HOME%\%AVD_NAME%.avd\config.ini" (
        echo [ERROR] AVD files not found under "%ANDROID_AVD_HOME%\%AVD_NAME%.avd".
        goto failed
    )
    echo Starting %AVD_NAME%...
    start "TrekGuard Android Emulator" "%EMULATOR%" -avd %AVD_NAME% -gpu auto -memory 3072 -cores 4
)

echo Waiting for %SERIAL% to connect...
set /a DEVICE_ATTEMPTS=0
:wait_device
call :device_ready
if "%DEVICE_READY%"=="1" goto wait_boot
set /a DEVICE_ATTEMPTS+=1
if %DEVICE_ATTEMPTS% GEQ 180 (
    echo [ERROR] Emulator did not connect within 6 minutes.
    goto failed
)
timeout /t 2 /nobreak >nul
goto wait_device

:wait_boot
echo Waiting for Android to finish booting...
set /a BOOT_ATTEMPTS=0
:boot_loop
"%ADB%" -s %SERIAL% shell getprop sys.boot_completed > "%STATE_FILE%" 2>nul
findstr /x /c:"1" "%STATE_FILE%" >nul 2>&1
if not errorlevel 1 goto emulator_ready
set /a BOOT_ATTEMPTS+=1
if %BOOT_ATTEMPTS% GEQ 180 (
    echo [ERROR] Android did not finish booting within 6 minutes.
    goto failed
)
timeout /t 2 /nobreak >nul
goto boot_loop

:emulator_ready
echo [2/3] Emulator is ready. Checking data storage...
"%ADB%" -s %SERIAL% shell df -h /data
if errorlevel 1 echo [WARN] Could not read emulator storage status.

if /I "%~1"=="rebuild" goto full_build
if not exist "%APK_PATH%" goto full_build
if not exist ".env" (
    echo [ERROR] .env file not found in the project folder.
    goto failed
)

echo [3/3] Running the existing debug APK. Use rebuild after code or native changes.
flutter run -d %SERIAL% --use-application-binary="%APK_PATH%" --dart-define-from-file=.env
goto finish

:full_build
echo [3/3] Building and running TrekGuard AI...
if not exist ".env" (
    echo [ERROR] .env file not found in the project folder.
    goto failed
)
flutter run -d %SERIAL% --dart-define-from-file=.env
goto finish

:device_ready
set "DEVICE_READY=0"
"%ADB%" -s %SERIAL% get-state > "%STATE_FILE%" 2>nul
findstr /x /c:"device" "%STATE_FILE%" >nul 2>&1
if not errorlevel 1 set "DEVICE_READY=1"
exit /b 0

:finish
set "RUN_EXIT=%ERRORLEVEL%"
echo.
echo Flutter exited with code %RUN_EXIT%.
pause
exit /b %RUN_EXIT%

:failed
echo.
echo Demo launcher stopped. See the error above.
pause
exit /b 1
