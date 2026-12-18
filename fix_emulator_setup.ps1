# Fix Emulator & Flutter - PowerShell 5.1 Compatible
# Chay voi quyen Administrator

Write-Host "=== BUOC 1: Kill emulator ghost processes ===" -ForegroundColor Cyan
$killed = 0
$names = @("emulator", "qemu-system-x86_64", "qemu-system-aarch64", "emulator64-x86")
foreach ($n in $names) {
    $p = Get-Process -Name $n -ErrorAction SilentlyContinue
    if ($p) {
        $p | Stop-Process -Force -ErrorAction SilentlyContinue
        $killed++
    }
}
if ($killed -gt 0) {
    Write-Host "  [OK] Da kill $killed tien trinh emulator." -ForegroundColor Green
} else {
    Write-Host "  [INFO] Khong co emulator nao dang chay." -ForegroundColor Yellow
}
Start-Sleep -Seconds 2

Write-Host ""
Write-Host "=== BUOC 2: Sua quyen flutter_tool_state ===" -ForegroundColor Cyan
$flutterState = "$env:APPDATA\.flutter_tool_state"
if (Test-Path $flutterState) {
    Start-Process -FilePath "takeown" -ArgumentList "/F `"$flutterState`" /A" -Wait -WindowStyle Hidden
    Start-Process -FilePath "icacls" -ArgumentList "`"$flutterState`" /grant `"$($env:USERNAME):(F)`"" -Wait -WindowStyle Hidden
    Remove-Item $flutterState -Force -ErrorAction SilentlyContinue
    Write-Host "  [OK] Da xoa .flutter_tool_state bi khoa." -ForegroundColor Green
} else {
    Write-Host "  [INFO] File da sach, khong can xoa." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== BUOC 3: Set bien moi truong Android SDK vinh vien ===" -ForegroundColor Cyan
$sdkPath = "$env:LOCALAPPDATA\Android\Sdk"
if (Test-Path $sdkPath) {
    [Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdkPath, "User")
    [Environment]::SetEnvironmentVariable("ANDROID_SDK_ROOT", $sdkPath, "User")
    
    $curPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    $adds = @(
        "$sdkPath\emulator",
        "$sdkPath\platform-tools",
        "$sdkPath\cmdline-tools\latest\bin"
    )
    foreach ($add in $adds) {
        if ((Test-Path $add) -and ($curPath -notlike "*$add*")) {
            $curPath = "$curPath;$add"
        }
    }
    [Environment]::SetEnvironmentVariable("PATH", $curPath, "User")
    Write-Host "  [OK] ANDROID_HOME = $sdkPath" -ForegroundColor Green
    Write-Host "  [OK] ANDROID_SDK_ROOT = $sdkPath" -ForegroundColor Green
    Write-Host "  [OK] PATH da duoc cap nhat." -ForegroundColor Green
} else {
    Write-Host "  [WARN] Khong tim thay SDK tai $sdkPath" -ForegroundColor Red
}

Write-Host ""
Write-Host "=== BUOC 4: Sua quyen thu muc .android ===" -ForegroundColor Cyan
$androidDir = "$env:USERPROFILE\.android"
if (Test-Path $androidDir) {
    Start-Process -FilePath "takeown" -ArgumentList "/F `"$androidDir`" /R /A /D Y" -Wait -WindowStyle Hidden
    Start-Process -FilePath "icacls" -ArgumentList "`"$androidDir`" /grant `"$($env:USERNAME):(OI)(CI)F`" /T /Q" -Wait -WindowStyle Hidden
    Write-Host "  [OK] Da cap quyen day du cho .android" -ForegroundColor Green
} else {
    New-Item -Path $androidDir -ItemType Directory -Force | Out-Null
    Write-Host "  [OK] Da tao thu muc .android moi." -ForegroundColor Green
}

Write-Host ""
Write-Host "=== BUOC 5: Xoa snapshot + lock file bi hong ===" -ForegroundColor Cyan
$avdDir = "$env:USERPROFILE\.android\avd"
if (Test-Path $avdDir) {
    $avdFolders = Get-ChildItem $avdDir -Directory -ErrorAction SilentlyContinue
    foreach ($avd in $avdFolders) {
        # Xoa lock files
        $locks = Get-ChildItem $avd.FullName -Filter "*.lock" -Recurse -ErrorAction SilentlyContinue
        foreach ($lock in $locks) {
            Remove-Item $lock.FullName -Force -ErrorAction SilentlyContinue
        }
        # Xoa snapshots cu
        $snap = Join-Path $avd.FullName "snapshots"
        if (Test-Path $snap) {
            Remove-Item $snap -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Xoa snapshot: $($avd.Name)" -ForegroundColor Green
        }
    }
    # Hien thi danh sach AVD
    $inis = Get-ChildItem $avdDir -Filter "*.ini" -ErrorAction SilentlyContinue
    if ($inis) {
        Write-Host "  [OK] Cac AVD hien co:" -ForegroundColor Green
        foreach ($ini in $inis) {
            Write-Host "       - $($ini.BaseName)" -ForegroundColor White
        }
    } else {
        Write-Host "  [WARN] Chua co AVD nao. Vao Android Studio tao AVD." -ForegroundColor Yellow
    }
} else {
    Write-Host "  [INFO] Thu muc AVD chua ton tai." -ForegroundColor Yellow
}

Write-Host ""
Write-Host "=== BUOC 6: Tao launch_emulator.bat ===" -ForegroundColor Cyan
$sdkForBat = "$env:LOCALAPPDATA\Android\Sdk"
$launchPath = "D:\Baitaplon\Danentang\Trekking\launch_emulator.bat"
$batLines = @(
    "@echo off",
    "title TrekGuard AI - Launch Emulator",
    "echo Dang khoi dong Android Emulator Pixel 7 API 36...",
    "echo.",
    "taskkill /IM emulator.exe /F >nul 2>&1",
    "timeout /t 2 /nobreak >nul",
    "del /F /Q ""%USERPROFILE%\.android\avd\Pixel_7_API_36.avd\*.lock"" >nul 2>&1",
    "del /F /Q ""%USERPROFILE%\.android\avd\Pixel_7_API_36.avd\hardware-qemu.ini.lock"" >nul 2>&1",
    "start """" ""$sdkForBat\emulator\emulator.exe"" -avd Pixel_7_API_36 -no-snapshot-load -gpu auto -memory 2048 -cores 4",
    "echo.",
    "echo [OK] Emulator dang khoi dong. Cho 15-20 giay...",
    "echo Sau khi emulator hien thi, chay: flutter run",
    "echo.",
    "pause"
)
$batLines | Set-Content -Path $launchPath -Encoding ASCII
Write-Host "  [OK] Da tao: $launchPath" -ForegroundColor Green

Write-Host ""
Write-Host "================================================================" -ForegroundColor Cyan
Write-Host "  HOAN THANH! Lam theo 3 buoc sau:" -ForegroundColor Green
Write-Host ""
Write-Host "  1. Mo terminal MOI (quan trong!)" -ForegroundColor Yellow
Write-Host "  2. Chay file: D:\Baitaplon\Danentang\Trekking\launch_emulator.bat" -ForegroundColor Yellow
Write-Host "  3. Cho 15-20s roi: cd D:\Baitaplon\Danentang\Trekking" -ForegroundColor Yellow
Write-Host "                      flutter run" -ForegroundColor Yellow
Write-Host "================================================================" -ForegroundColor Cyan
