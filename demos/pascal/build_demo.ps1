# Build the zScrapling-LF Pascal demos (Windows PowerShell)
# Usage:
#   $env:Z_CORE_DIR = "<directory holding Z.Core.pas and other Z core units>"
#   powershell -File demos\pascal\build_demo.ps1
# Optional: -Lazbuild "<path to lazbuild.exe>", or set LAZBUILD / DCC64_RSVARS.
# Z core units are copied into demos\pascal\Temp\zcore at build time and are not committed.
param(
    [string]$Lazbuild = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Split-Path -Parent (Split-Path -Parent $root)

if (-not $Lazbuild) {
    if ($env:LAZBUILD) { $Lazbuild = $env:LAZBUILD }
    else {
        $candidate = Get-ChildItem -Path (Join-Path $env:ProgramFiles 'lazarus') -Filter 'lazbuild.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($candidate) { $Lazbuild = $candidate.FullName }
        else { $cmd = Get-Command lazbuild.exe -ErrorAction SilentlyContinue; if ($cmd) { $Lazbuild = $cmd.Source } }
    }
}
if (-not $Lazbuild) { throw 'lazbuild.exe not found; pass -Lazbuild or set LAZBUILD.' }

if (-not (Test-Path "$root\Temp\zcore\Z.Core.pas")) {
    $src = $env:Z_CORE_DIR
    if (-not $src -or -not (Test-Path $src)) { throw 'Set Z_CORE_DIR to the folder containing Z.Core.pas before building.' }
    Write-Host "Sync Z core units from $src to $root\Temp\zcore ..."
    New-Item -ItemType Directory -Force -Path "$root\Temp\zcore" | Out-Null
    Copy-Item (Join-Path $src '*.pas'), (Join-Path $src '*.inc') "$root\Temp\zcore" -Force
    if (Test-Path "$src\Z.MD5_64.obj") { Copy-Item "$src\Z.MD5_*.obj" "$root\Temp\zcore\" -Force }
}
Copy-Item "$repo\clients\pascal\Scrapling.*.pas" "$root\Common\" -Force
Copy-Item "$repo\clients\pascal\lf\*.pas" "$root\Common\" -Force

if (Test-Path "$repo\deploy") {
    New-Item -ItemType Directory -Force -Path "$root\Binary" | Out-Null
    Get-ChildItem "$repo\deploy\*.dll" | ForEach-Object {
        if (-not (Test-Path "$root\Binary\$($_.Name)")) { Copy-Item $_.FullName "$root\Binary\" }
    }
}

$projects = @(
    '_1508_zScrapling_CLI\zScrapling_CLI.lpi',
    '_1509_zScrapling_Studio\zScrapling_Studio.lpi',
    '_1570_zScrapling_TutorialOutline\_1570_zScrapling_TutorialOutline.lpi',
    '_1571_zScrapling_BookPriceCompare\_1571_zScrapling_BookPriceCompare.lpi',
    '_1572_zScrapling_EventScout\_1572_zScrapling_EventScout.lpi',
    '_1573_zScrapling_TagRanking\_1573_zScrapling_TagRanking.lpi',
    '_1574_zScrapling_ThemeCards\_1574_zScrapling_ThemeCards.lpi',
    '_1575_zScrapling_LinkAtlas\_1575_zScrapling_LinkAtlas.lpi',
    '_1576_zScrapling_BlobSnapshot\_1576_zScrapling_BlobSnapshot.lpi',
    '_1577_zScrapling_JobsDigest\_1577_zScrapling_JobsDigest.lpi',
    '_1578_zScrapling_BatchSitePulse\_1578_zScrapling_BatchSitePulse.lpi',
    '_1579_zScrapling_CrawlBench\_1579_zScrapling_CrawlBench.lpi'
)
Push-Location $root
try {
    foreach ($p in $projects) {
        & $Lazbuild $p | Out-Host
        if ($LASTEXITCODE -ne 0) { throw "lazbuild failed: $p" }
    }
    $rsvars = $env:DCC64_RSVARS
    if (-not $rsvars) {
        $studioRoot = Join-Path $env:ProgramFiles(x86) 'Embarcadero\Studio'
        if (Test-Path $studioRoot) {
            $found = Get-ChildItem $studioRoot -Recurse -Filter 'rsvars.bat' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found) { $rsvars = $found.FullName }
        }
    }
    if ($rsvars -and (Test-Path $rsvars) -and (Test-Path "$root\_1580_zScrapling_DelphiCompat\zScrapling_Compat.dpr")) {
        $dpr = Join-Path $root '_1580_zScrapling_DelphiCompat'
        New-Item -ItemType Directory -Force -Path "$root\Temp\dcu\_1580_zScrapling_DelphiCompat" | Out-Null
        Copy-Item "$root\Temp\zcore\Z.MD5_*.obj" $dpr -Force -ErrorAction SilentlyContinue
        $cmd = 'call "' + $rsvars + '" >nul && cd /d "' + $dpr + '" && dcc64 -B -Q -U"..\Common;..\Temp\zcore" -I"..\Common;..\Temp\zcore" -NSSystem -E"..\Binary" -NU"..\Temp\dcu\_1580_zScrapling_DelphiCompat" zScrapling_Compat.dpr'
        cmd /c $cmd | Out-Host
        if ($LASTEXITCODE -ne 0) { throw 'dcc64 failed: _1580_zScrapling_DelphiCompat Delphi compatibility demo' }
    } else { Write-Host 'Delphi compiler not found; skipped _1580_zScrapling_DelphiCompat compatibility demo.' }
    Write-Host 'BUILD_OK'
} finally {
    Pop-Location
}
