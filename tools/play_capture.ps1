<#
.SYNOPSIS
    Launch E.V.O.: Search for Eden (USA) locally with Tier-2 hotspot logging captured into .tmp\manual_captures\.
#>
[CmdletBinding()]
param(
    [string]$RomPath = "",
    [int]$Frames = 0,
    [switch]$NoLauncher,
    [switch]$Headless,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$ExtraArgs
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$RepoRoot = Split-Path -Parent $PSScriptRoot
$TmpRoot = Join-Path $RepoRoot ".tmp"
$CapturesRoot = Join-Path $TmpRoot "manual_captures"
$Stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$SessionDir = Join-Path $CapturesRoot "capture_$Stamp"
$DataDir = Join-Path $SessionDir "data"
$CoverageDir = Join-Path $SessionDir "coverage"
$DumpDir = Join-Path $SessionDir "dump"

New-Item -ItemType Directory -Force -Path $TmpRoot, $CapturesRoot, $SessionDir, $DataDir, $CoverageDir, $DumpDir | Out-Null

# Lock temporary directories inside workspace .tmp/
$env:TMP = $TmpRoot
$env:TEMP = $TmpRoot
$env:TMPDIR = $TmpRoot

$ExePath = Join-Path $RepoRoot "build\EVOSearchForEdenSNESRecomp.exe"
if (-not (Test-Path -LiteralPath $ExePath)) {
    throw "Executable not found: $ExePath. Run cmake --build build --parallel 4 first."
}

if ([string]::IsNullOrWhiteSpace($RomPath)) {
    if (-not [string]::IsNullOrWhiteSpace($env:SNESRECOMP_ROM)) {
        $RomPath = $env:SNESRECOMP_ROM
    } else {
        $RomPath = Join-Path $RepoRoot "E.V.O. - Search for Eden (USA).sfc"
    }
}
if (-not (Test-Path -LiteralPath $RomPath)) {
    throw "ROM not found: $RomPath"
}

$ManifestPath = Join-Path $SessionDir "tier2_manifest.json"
$JournalPath = Join-Path $SessionDir "tier2_journal.jsonl"
$ConfigPath = Join-Path $SessionDir "config.ini"

$env:SNESRECOMP_LLE_BOUNCE = "1"
$env:SNESRECOMP_TIER2_CAPTURE = "1"
$env:SNESRECOMP_TIER2_MANIFEST = $ManifestPath
$env:SNESRECOMP_TIER2_JOURNAL = $JournalPath
$env:SNESRECOMP_DATA_DIR = $DataDir
$env:SNESRECOMP_COVERAGE_DIR = $CoverageDir
$env:SNESRECOMP_DUMP_DIR = $DumpDir

if ($Frames -gt 0) {
    $env:SNESRECOMP_RUN_FRAMES = [string]$Frames
}
if ($Headless) {
    $env:SDL_VIDEODRIVER = "dummy"
    $env:SDL_AUDIODRIVER = "dummy"
    $env:SDL_RENDER_DRIVER = "software"
}

$LaunchArgs = @(
    "--config", $ConfigPath,
    "--rom", $RomPath,
    "--coverage-capture=on"
)
if ($NoLauncher) {
    $LaunchArgs += "--no-launcher"
}
if ($ExtraArgs) {
    $LaunchArgs += $ExtraArgs
}

Write-Host "Starting: $ExePath"
Write-Host "Tier-2 manifest : $ManifestPath"
Write-Host "Tier-2 journal  : $JournalPath"
Write-Host "Coverage dir    : $CoverageDir"

$global:LASTEXITCODE = 0
Push-Location (Split-Path -Parent $ExePath)
try {
    & $ExePath @LaunchArgs
    $Code = if (Test-Path variable:LASTEXITCODE) { [int]$LASTEXITCODE } else { 0 }
}
finally {
    Pop-Location
}

exit $Code
