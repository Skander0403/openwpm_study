# inspect.ps1 - List data/ and run the usual SQLite checks (one command from PowerShell).
# Usage: cd ...\openwpm_study ; .\inspect.ps1

$ErrorActionPreference = "Stop"
$Root = (Resolve-Path $PSScriptRoot).Path
Set-Location $Root

function ConvertTo-WslPath {
    param([Parameter(Mandatory)][string]$WindowsPath)
    $p = $WindowsPath.TrimEnd('\') -replace '\\', "/"
    if ($p -match "^([A-Za-z]):(/.*)$") {
        return "/mnt/" + $Matches[1].ToLower() + $Matches[2]
    }
    throw "Cannot convert to WSL path: $WindowsPath"
}

Write-Host ""
Write-Host "=== data/ ===" -ForegroundColor Cyan
$dataDir = Join-Path $Root "data"
if (-not (Test-Path $dataDir)) {
    Write-Host "No data folder. Run a crawl in WSL first: bash run.sh" -ForegroundColor Yellow
    exit 0
}
Get-ChildItem $dataDir -Force | Format-Table Name, Length, LastWriteTime -AutoSize

$dbWin = Join-Path $Root "data\crawl-data.sqlite"
if (-not (Test-Path $dbWin)) {
    Write-Host ""
    Write-Host "No crawl-data.sqlite yet." -ForegroundColor Yellow
    exit 0
}

$hasSqlite3 = $null -ne (Get-Command sqlite3 -ErrorAction SilentlyContinue)
$dirWsl = ConvertTo-WslPath $Root

function Run-Query {
    param([string]$Label, [string]$Sql)
    Write-Host ""
    Write-Host "=== $Label ===" -ForegroundColor Cyan
    if ($hasSqlite3) {
        & sqlite3 $dbWin $Sql
    } else {
        # Pipe SQL into sqlite3 in WSL (avoids quote-escaping nightmares)
        $Sql | wsl.exe bash -c "cd '$dirWsl' && sqlite3 data/crawl-data.sqlite"
    }
}

Run-Query "tables" "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name;"
Run-Query "site_visits" "SELECT * FROM site_visits;"
Run-Query "counts" @"
SELECT 'http_requests', count(*) FROM http_requests
UNION ALL SELECT 'javascript', count(*) FROM javascript
UNION ALL SELECT 'site_visits', count(*) FROM site_visits;
"@

Write-Host ""
Write-Host "Done." -ForegroundColor Green
if (-not $hasSqlite3) {
    Write-Host "Used WSL sqlite3. Optional: winget install SQLite.SQLite" -ForegroundColor DarkGray
}
