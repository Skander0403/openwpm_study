# docker-run.ps1
# Bootstraps a Docker-based OpenWPM environment and runs crawl/demo_crawl.py.
#
# Run this from inside the openwpm_study folder:
#     .\docker-run.ps1
#
# The first run takes ~10 min (clone + image build). Subsequent runs are seconds.

$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

$ImageTag      = "openwpm-study:latest"
$RepoDir       = Join-Path $PSScriptRoot ".openwpm-src"
$OpenWPMRepo   = "https://github.com/openwpm/OpenWPM.git"
$DataDir       = Join-Path $PSScriptRoot "data"

# ---- 1. Sanity checks ---------------------------------------------------------

function Require-Cmd($name) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        Write-Error "$name was not found on PATH. Install it before running this script."
    }
}
Require-Cmd docker
Require-Cmd git

try { docker info | Out-Null } catch {
    Write-Error "Docker daemon is not reachable. Start Docker Desktop and wait until it reports 'running'."
}

# ---- 2. Clone OpenWPM source (idempotent) ------------------------------------

if (-not (Test-Path $RepoDir)) {
    Write-Host "[1/3] Cloning OpenWPM into .openwpm-src/ ..." -ForegroundColor Cyan
    git clone --depth=1 $OpenWPMRepo $RepoDir
} else {
    Write-Host "[1/3] OpenWPM source already present in .openwpm-src/ (skipping clone)." -ForegroundColor DarkGray
}

# ---- 3. Build the image (idempotent thanks to Docker layer cache) ------------

Write-Host "[2/3] Building image $ImageTag (first build ~10 min, cached afterwards) ..." -ForegroundColor Cyan
docker build -t $ImageTag $RepoDir

# ---- 4. Run the demo crawl ---------------------------------------------------

if (-not (Test-Path $DataDir)) { New-Item -ItemType Directory -Path $DataDir | Out-Null }

Write-Host "[3/3] Running crawl/demo_crawl.py inside the container ..." -ForegroundColor Cyan
docker run --rm -it `
    --shm-size=2g `
    -v "${PSScriptRoot}:/opt/OpenWPM/work" `
    $ImageTag `
    conda run --no-capture-output -n openwpm python /opt/OpenWPM/work/crawl/demo_crawl.py

Write-Host "Done. Inspect data/crawl-data.sqlite, data/screenshots/, data/sources/." -ForegroundColor Green
