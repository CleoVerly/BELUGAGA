# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# install-deps.ps1 — Restore toolchain Belugaga (MSYS2 UCRT64)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# Pasang ulang MSYS2 + semua paket yang dibutuhkan Belugaga
# (CMake, Ninja, GCC, Qt6, MLT, FFmpeg, SDL2, pkgconf).
#
# Jalankan:
#   powershell -ExecutionPolicy Bypass -File scripts\install-deps.ps1

$ErrorActionPreference = 'Stop'
$bash = 'C:\msys64\usr\bin\bash.exe'

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host " BELUGAGA - Restore toolchain (MSYS2)" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan

# 1) Pastikan MSYS2 terpasang; kalau belum, pasang via winget.
if (-not (Test-Path $bash)) {
    Write-Host "[*] MSYS2 belum ada. Memasang via winget..." -ForegroundColor Yellow
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget install --id MSYS2.MSYS2 -e --accept-source-agreements --accept-package-agreements
    } else {
        Write-Host "[!] winget tidak ada. Unduh installer manual dari https://www.msys2.org lalu jalankan ulang skrip ini." -ForegroundColor Red
        return
    }
}
if (-not (Test-Path $bash)) {
    Write-Host "[!] MSYS2 tetap tidak ditemukan di C:\msys64. Batal." -ForegroundColor Red
    return
}

# 2) Update database + core MSYS2 (dua kali; runtime bisa minta restart shell).
Write-Host "[*] Sinkronisasi & update MSYS2..." -ForegroundColor Yellow
& $bash -lc "pacman -Syu --noconfirm"
& $bash -lc "pacman -Syu --noconfirm"

# 3) Pasang paket UCRT64 yang dipakai Belugaga.
$pkgs = @(
    'mingw-w64-ucrt-x86_64-toolchain',      # gcc, g++, binutils
    'mingw-w64-ucrt-x86_64-cmake',
    'mingw-w64-ucrt-x86_64-ninja',
    'mingw-w64-ucrt-x86_64-pkgconf',
    'mingw-w64-ucrt-x86_64-qt6-base',        # Core, Gui
    'mingw-w64-ucrt-x86_64-qt6-declarative', # Quick, QuickControls2, QML
    'mingw-w64-ucrt-x86_64-qt6-multimedia',  # QtMultimedia (QVideoSink, QAudioSink)
    'mingw-w64-ucrt-x86_64-qt6-shadertools', # dependency runtime Quick/Multimedia
    'mingw-w64-ucrt-x86_64-mlt',             # libmlt + mlt++ + plugin
    'mingw-w64-ucrt-x86_64-ffmpeg',          # producer avformat
    'mingw-w64-ucrt-x86_64-SDL2'             # audio/output backend MLT
) -join ' '

Write-Host "[*] Memasang paket:`n    $pkgs" -ForegroundColor Yellow
& $bash -lc "pacman -S --needed --noconfirm $pkgs"

Write-Host ""
Write-Host "[+] Selesai. Build ulang proyek dengan:" -ForegroundColor Green
Write-Host "    cmake --preset msys2-debug" -ForegroundColor Gray
Write-Host "    cmake --build --preset debug" -ForegroundColor Gray
Write-Host "    .\run.ps1" -ForegroundColor Gray
