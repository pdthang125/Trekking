@echo off
setlocal
title TrekGuard AI - Launch Emulator
set "ANDROID_AVD_HOME=E:\Android\avd"
set "ANDROID_SDK_ROOT=C:\Users\MY ASUS\AppData\Local\Android\Sdk"
set "ANDROID_HOME=%ANDROID_SDK_ROOT%"
set "GRADLE_USER_HOME=E:\Gradle"
set "ADB=%ANDROID_SDK_ROOT%\platform-tools\adb.exe"
set "EMULATOR=%ANDROID_SDK_ROOT%\emulator\emulator.exe"
set "AVD_NAME=Pixel_7_API_36"
set "SERIAL=emulator-5554"
set "STATE_FILE=%TEMP%\trekguard_emulator_state.txt"

echo Checking Android Emulator %AVD_NAME%...
if not exist "%ADB%" (
    echo [ERROR] ADB not found: "%ADB%"
    goto failed
)
if not exist "%EMULATOR%" (
    echo [ERROR] Emulator executable not found: "%EMULATOR%"
    goto failed
)
if not exist "%ANDROID_AVD_HOME%\%AVD_NAME%.avd\config.ini" (
    echo [ERROR] AVD files not found under "%ANDROID_AVD_HOME%\%AVD_NAME%.avd".
    echo Check ANDROID_AVD_HOME and the AVD name in Android Studio.
    goto failed
)

"%ADB%" start-server
if errorlevel 1 (
    echo [ERROR] ADB server could not start. Close stale adb.exe processes and retry.
    goto failed
)

call :device_ready
if "%DEVICE_READY%"=="1" (
    echo Emulator is already connected. Reusing %SERIAL%.
    goto wait_boot
)

tasklist /FI "IMAGENAME eq emulator.exe" /NH | find /I "emulator.exe" >nul
if not errorlevel 1 (
    echo An emulator process is already running. Waiting for ADB instead of opening another one...
) else (
    echo Starting %AVD_NAME%...
    start "TrekGuard Android Emulator" "%EMULATOR%" -avd %AVD_NAME% -gpu auto -memory 1536 -cores 2
)

echo Waiting for %SERIAL% to connect to ADB...
set /a DEVICE_ATTEMPTS=0
:wait_device
call :device_ready
if "%DEVICE_READY%"=="1" goto wait_boot
set /a DEVICE_ATTEMPTS+=1
if %DEVICE_ATTEMPTS% GEQ 180 (
    echo [ERROR] Emulator did not connect within 6 minutes.
    echo Check the emulator window and Android Studio Device Manager for startup errors.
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
if not errorlevel 1 goto ready
set /a BOOT_ATTEMPTS+=1
if %BOOT_ATTEMPTS% GEQ 180 (
    echo [ERROR] ADB connected, but Android did not finish booting within 6 minutes.
    goto failed
)
timeout /t 2 /nobreak >nul
goto boot_loop

:ready
"%ADB%" -s %SERIAL% emu geo fix 108.2532 15.9752 >nul 2>&1
echo.
echo [READY] Android Emulator is booted (GPS: VKU Da Nang 15.9752, 108.2532).
echo Run app: .\run_full_app.bat -d %SERIAL% --no-pub
echo.
pause
exit /b 0

:device_ready
set "DEVICE_READY=0"
"%ADB%" -s %SERIAL% get-state > "%STATE_FILE%" 2>nul
findstr /x /c:"device" "%STATE_FILE%" >nul 2>&1
if not errorlevel 1 set "DEVICE_READY=1"
exit /b 0

:failed
echo.
echo Launcher stopped. Fix the reported path/ADB/emulator issue, then run .\launch_emulator.bat again.
pause
exit /b 1
