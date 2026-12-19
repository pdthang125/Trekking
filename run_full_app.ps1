param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]] $FlutterArguments
)

$ErrorActionPreference = 'Stop'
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
    & flutter run -t lib/main.dart "--dart-define-from-file=$defineFile" @FlutterArguments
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
