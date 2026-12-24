# Build the zScrapling-LF Pascal demos (Windows PowerShell)
# Usage:
#   $env:Z_CORE_DIR = "<directory holding Z.Core.pas and other Z core units>"
#   powershell -File demos\pascal\build_demo.ps1
# Z core units are copied into demos\pascal\Temp\zcore at build time and are not committed.
param(
    [string]$Lazbuild = 'lazbuild'
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Split-Path -Parent (Split-Path -Parent $root)

if (-not (Test-Path "$root\Temp\zcore\Z.Core.pas")) {
    $src = $env:Z_CORE_DIR
    if (-not $src -or -not (Test-Path $src)) { throw 'Set Z_CORE_DIR to the folder containing Z.Core.pas before building.' }
    Write-Host "Sync Z core units from $src to $root\Temp\zcore ..."
    New-Item -ItemType Directory -Force -Path "$root\Temp\zcore" | Out-Null
    Copy-Item (Join-Path $src '*.pas'), (Join-Path $src '*.inc') "$root\Temp\zcore" -Force
}
Copy-Item "$repo\clients\pascal\Scrapling.*.pas" "$root\Common\" -Force
Copy-Item "$repo\clients\pascal\lf\*.pas" "$root\Common\" -Force

if (Test-Path "$repo\deploy") {
    New-Item -ItemType Directory -Force -Path "$root\Binary" | Out-Null
    Get-ChildItem "$repo\deploy\*.dll" | ForEach-Object {
        if (-not (Test-Path "$root\Binary\$($_.Name)")) { Copy-Item $_.FullName "$root\Binary\" }
    }
}

Push-Location $root
try {
    & $Lazbuild '_1508_zScrapling_CLI\zScrapling_CLI.lpi' | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'lazbuild failed: 1508' }
    & $Lazbuild '_1509_zScrapling_Studio\zScrapling_Studio.lpi' | Out-Host
    if ($LASTEXITCODE -ne 0) { throw 'lazbuild failed: 1509' }
    Write-Host 'BUILD_OK'
} finally {
    Pop-Location
}