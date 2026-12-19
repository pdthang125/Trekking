param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $FlutterArguments
)

$ErrorActionPreference = 'Stop'
$installOnly = $FlutterArguments -contains '--install-only'
$flutterArguments = @($FlutterArguments | Where-Object { $_ -ne '--install-only' })
if (Test-Path -LiteralPath 'E:\Gradle') {
  $env:GRADLE_USER_HOME = 'E:\Gradle'
}
$projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$envPath = Join-Path $projectRoot '.env'
if (-not (Test-Path -LiteralPath $envPath)) {
  throw 'Không tìm thấy .env. Tạo .env từ cấu hình cá nhân trước khi chạy app.'
}

$defines = @{}
foreach ($line in Get-Content -LiteralPath $envPath -Encoding utf8) {
  if ($line -match '^\s*([^#\s][^=]*)=(.*)$') {
    $key = $matches[1].Trim()
    $value = $matches[2].Trim()
    if (($value.StartsWith('"') -and $value.EndsWith('"')) -or
        ($value.StartsWith("'") -and $value.EndsWith("'"))) {
      $value = $value.Substring(1, $value.Length - 2)
    }
    $defines[$key] = $value
  }
}

$defineFile = Join-Path $env:TEMP ("trekguard-defines-{0}.json" -f [guid]::NewGuid())
try {
  $json = $defines | ConvertTo-Json -Compress
  [System.IO.File]::WriteAllText(
    $defineFile,
    $json,
    [System.Text.UTF8Encoding]::new($false)
  )
  Push-Location $projectRoot
  try {
    if ($installOnly) {
      $deviceId = 'emulator-5554'
      $buildArguments = [System.Collections.Generic.List[string]]::new()
      for ($i = 0; $i -lt $flutterArguments.Count; $i++) {
        if ($flutterArguments[$i] -in @('-d', '--device-id')) {
          if ($i + 1 -lt $flutterArguments.Count) {
            $deviceId = $flutterArguments[++$i]
          }
          continue
        }
        if ($flutterArguments[$i] -like '--device-id=*') {
          $deviceId = $flutterArguments[$i].Substring('--device-id='.Length)
          continue
        }
        $buildArguments.Add($flutterArguments[$i])
      }

      Write-Host '[1/3] Building debug APK without starting the Dart VM service...'
      & flutter build apk --debug "--dart-define-from-file=$defineFile" @buildArguments
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

      $sdkRoot = $env:ANDROID_SDK_ROOT
      if (-not $sdkRoot) { $sdkRoot = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
      $adb = Join-Path $sdkRoot 'platform-tools\adb.exe'
      if (-not (Test-Path -LiteralPath $adb)) {
        throw "Không tìm thấy ADB tại $adb. Khởi động emulator và kiểm tra Android SDK."
      }

      Write-Host "[2/3] Installing APK on $deviceId..."
      & $adb -s $deviceId install -r 'build/app/outputs/flutter-apk/app-debug.apk'
      if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

      Write-Host '[3/3] Launching TrekGuard AI...'
      & $adb -s $deviceId shell am force-stop com.example.trekguard_ai
      & $adb -s $deviceId shell monkey -p com.example.trekguard_ai 1
      exit $LASTEXITCODE
    }

    & flutter run -t lib/main.dart "--dart-define-from-file=$defineFile" @flutterArguments
    exit $LASTEXITCODE
  }
  finally {
    Pop-Location
  }
}
finally {
  if (Test-Path -LiteralPath $defineFile) {
    Remove-Item -LiteralPath $defineFile -Force
  }
}
