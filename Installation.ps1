# Installation.ps1

$ErrorActionPreference = "Stop"

$RequiredAddons = @(
    "[gn]gn_vr_char_plus_vrmod",
    "[gn]gn_vr_character_system"
)
$RequiredGamemodes = @(
    "darkrp"
)
$RequiredBinaries = @(
    "gmcl_vrmod_win32.dll",
    "gmcl_vrmod_win64.dll"
)

function Fail($msg) {
    Write-Host "[FAIL] $msg" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path ".\addons") -or -not (Test-Path ".\gamemodes") -or -not (Test-Path ".\lua\bin")) {
    Fail "Missing .\addons, .\gamemodes or .\lua\bin next to Installation.ps1 - the archive extraction looks incomplete or corrupted."
}

foreach ($addon in $RequiredAddons) {
    if (-not (Test-Path ".\addons\$addon")) {
        Fail "Repo is missing expected addon '$addon'. Re-download the archive."
    }
}

foreach ($gm in $RequiredGamemodes) {
    if (-not (Test-Path ".\gamemodes\$gm")) {
        Fail "Repo is missing expected gamemode '$gm'. Re-download the archive."
    }
}

foreach ($bin in $RequiredBinaries) {
    if (-not (Test-Path ".\lua\bin\$bin")) {
        Fail "Repo is missing expected binary '$bin'. Re-download the archive."
    }
}

$TargetRoot = Resolve-Path ".."

if (-not (Test-Path "$TargetRoot\gameinfo.txt")) {
    Fail "Parent folder '$TargetRoot' doesn't look like a garrysmod install (no gameinfo.txt found). Run the quick-install script from inside your garrysmod folder."
}

Write-Host "Target install: $TargetRoot" -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path "$TargetRoot\addons" | Out-Null
New-Item -ItemType Directory -Force -Path "$TargetRoot\gamemodes" | Out-Null
New-Item -ItemType Directory -Force -Path "$TargetRoot\lua\bin" | Out-Null

foreach ($addon in $RequiredAddons) {
    Write-Host "Installing addon: $addon" -ForegroundColor Yellow
    robocopy ".\addons\$addon" "$TargetRoot\addons\$addon" /E /NFL /NDL /NJH /NJS | Out-Null
    if ($LASTEXITCODE -ge 8) {
        Fail "robocopy failed installing addon '$addon' (exit code $LASTEXITCODE)."
    }
}

foreach ($gm in $RequiredGamemodes) {
    Write-Host "Installing gamemode: $gm" -ForegroundColor Yellow
    robocopy ".\gamemodes\$gm" "$TargetRoot\gamemodes\$gm" /E /NFL /NDL /NJH /NJS | Out-Null
    if ($LASTEXITCODE -ge 8) {
        Fail "robocopy failed installing gamemode '$gm' (exit code $LASTEXITCODE)."
    }
}

foreach ($bin in $RequiredBinaries) {
    Write-Host "Installing binary module: $bin" -ForegroundColor Yellow
    Copy-Item ".\lua\bin\$bin" "$TargetRoot\lua\bin\$bin" -Force
}

$ok = $true

foreach ($addon in $RequiredAddons) {
    if (-not (Test-Path "$TargetRoot\addons\$addon")) {
        Write-Host "[FAIL] addon '$addon' did not land in target addons folder" -ForegroundColor Red
        $ok = $false
    }
}
foreach ($gm in $RequiredGamemodes) {
    if (-not (Test-Path "$TargetRoot\gamemodes\$gm\gamemode")) {
        Write-Host "[FAIL] gamemode '$gm' looks incomplete (missing .\gamemode subfolder)" -ForegroundColor Red
        $ok = $false
    }
}
foreach ($bin in $RequiredBinaries) {
    if (-not (Test-Path "$TargetRoot\lua\bin\$bin")) {
        Write-Host "[FAIL] binary '$bin' did not land in target lua\bin folder" -ForegroundColor Red
        $ok = $false
    }
}

if (-not $ok) {
    Fail "Install finished with validation errors - see above."
}

Write-Host ""
Write-Host "Installed successfully:" -ForegroundColor Green
foreach ($addon in $RequiredAddons) { Write-Host "  addons\$addon" }
foreach ($gm in $RequiredGamemodes) { Write-Host "  gamemodes\$gm" }
foreach ($bin in $RequiredBinaries) { Write-Host "  lua\bin\$bin" }
Write-Host ""
Write-Host "openvr_api.dll is required alongside gmod.exe (GarrysMod\bin\) for the VR module to load - this is part of a normal GMod install and is not touched by this installer." -ForegroundColor DarkYellow
