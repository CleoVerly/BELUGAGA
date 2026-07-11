# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# cleanup.ps1 — Final Project Cleanup Script
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# This script will be run ONLY when the project is declared 
# completely finished by the user. It removes all temporary 
# build files and compiler cache to free up space.

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host " BELUGAGA - Final Project Cleanup " -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

$workspace = "C:\Users\Leviathans\dev\Belugaga"

# 1. Remove CMake Build directory
$buildDir = Join-Path $workspace "build"
if (Test-Path $buildDir) {
    Write-Host "[*] Removing build artifacts and CMake cache ($buildDir)..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force $buildDir
    Write-Host "[+] Build directory removed." -ForegroundColor Green
} else {
    Write-Host "[-] Build directory not found, skipping." -ForegroundColor Gray
}

# 2. Clean MSYS2 pacman package cache (keeps only currently installed versions)
Write-Host "[*] Cleaning MSYS2 package cache (pacman)..." -ForegroundColor Yellow
$msysBash = "C:\msys64\usr\bin\bash.exe"
if (Test-Path $msysBash) {
    # Using 'pacman -Sc --noconfirm' removes old uninstalled packages from the cache
    & $msysBash -lc "pacman -Sc --noconfirm"
    Write-Host "[+] MSYS2 cache cleaned." -ForegroundColor Green
} else {
    Write-Host "[-] MSYS2 bash not found, skipping package cache cleanup." -ForegroundColor Gray
}

# 3. Remove .qt cache directory if exists
$qtCache = Join-Path $workspace ".qt"
if (Test-Path $qtCache) {
    Write-Host "[*] Removing .qt qmllint cache..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force $qtCache
    Write-Host "[+] Qt cache removed." -ForegroundColor Green
}

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host " Cleanup Complete! " -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Cyan
