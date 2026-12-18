$ErrorActionPreference = 'Stop'

$mapDir = $PSScriptRoot
$composeFile = Join-Path $mapDir 'docker-compose.yml'
$dataDir = Join-Path $mapDir 'data'
$sourcePbf = Join-Path $dataDir 'vietnam-latest.osm.pbf'

New-Item -ItemType Directory -Force -Path $dataDir | Out-Null

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
  throw 'Cần cài Docker Desktop và bật Docker Compose trước.'
}
docker info *> $null
if ($LASTEXITCODE -ne 0) {
  throw 'Docker Desktop chưa chạy. Hãy khởi động Docker rồi chạy lại script.'
}

if (-not (Test-Path -LiteralPath $sourcePbf)) {
  Write-Host 'Đang tải dữ liệu OSM Việt Nam (khoảng 320 MB) từ Geofabrik...'
  Invoke-WebRequest `
    -Uri 'https://download.geofabrik.de/asia/vietnam-latest.osm.pbf' `
    -OutFile $sourcePbf
}

Write-Host 'Đang cắt dữ liệu khu vực Trung Việt Nam quanh Đà Nẵng...'
docker compose -f $composeFile --profile prepare run --build --rm osmium
if ($LASTEXITCODE -ne 0) { throw 'Không tạo được central-vietnam.osm.pbf.' }

Write-Host 'Đang import dữ liệu vào tile server. Lần đầu có thể mất nhiều thời gian...'
docker compose -f $composeFile --profile prepare run --rm import
if ($LASTEXITCODE -ne 0) { throw 'Import OSM vào tile server thất bại.' }

Write-Host 'Đang khởi động tile server tại http://localhost:8080 ...'
docker compose -f $composeFile up -d tiles
if ($LASTEXITCODE -ne 0) { throw 'Không khởi động được tile server.' }

Write-Host 'Tile server sẵn sàng: http://localhost:8080/tile/{z}/{x}/{y}.png'
