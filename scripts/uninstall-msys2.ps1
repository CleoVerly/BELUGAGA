# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# uninstall-msys2.ps1 — HAPUS TOTAL toolchain (MSYS2 / C:\msys64)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# PERINGATAN: ini menghapus SELURUH MSYS2 (CMake, Ninja, GCC, Qt6, MLT,
# FFmpeg, SDL2, dst). TIDAK bisa dibalik tanpa install ulang total.
# Setelah ini proyek Belugaga TIDAK bisa di-build lagi.
#
# Jalankan sendiri (bukan lewat agent) karena menghapus path sistem:
#   powershell -ExecutionPolicy Bypass -File scripts\uninstall-msys2.ps1

$ErrorActionPreference = 'Stop'
$target = 'C:\msys64'

Write-Host "=========================================" -ForegroundColor Red
Write-Host " HAPUS TOTAL MSYS2 ($target)" -ForegroundColor Red
Write-Host "=========================================" -ForegroundColor Red

if (-not (Test-Path $target)) {
    Write-Host "[-] $target tidak ada — tidak ada yang dihapus." -ForegroundColor Gray
    return
}

# Konfirmasi manual
$ans = Read-Host "Ketik HAPUS untuk melanjutkan"
if ($ans -ne 'HAPUS') {
    Write-Host "[x] Dibatalkan." -ForegroundColor Yellow
    return
}

# 1) Hentikan proses yang mengunci file di dalam MSYS2
Get-Process -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -like "$target\*" } |
    ForEach-Object { Write-Host "[*] Stop $($_.Name)"; Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }

# 2) Pakai uninstaller resmi MSYS2 jika ada (paling bersih)
$uninst = Join-Path $target 'uninstall.exe'
if (Test-Path $uninst) {
    Write-Host "[*] Menjalankan uninstaller resmi MSYS2..." -ForegroundColor Yellow
    & $uninst pr --confirm-command purge
}

# 3) Hapus sisa direktori (read-only pun dipaksa)
if (Test-Path $target) {
    Write-Host "[*] Menghapus sisa $target ..." -ForegroundColor Yellow
    Get-ChildItem $target -Recurse -Force -ErrorAction SilentlyContinue |
        ForEach-Object { try { $_.Attributes = 'Normal' } catch {} }
    Remove-Item -LiteralPath $target -Recurse -Force
}

if (Test-Path $target) {
    Write-Host "[!] Masih ada sisa — mungkin ada file terkunci. Tutup semua terminal/aplikasi lalu ulangi." -ForegroundColor Red
} else {
    Write-Host "[+] $target terhapus total (~3.12 GB dibebaskan)." -ForegroundColor Green
    Write-Host "    Catatan: entri PATH/env MSYS2 mungkin masih tersisa di sistem; hapus manual bila perlu." -ForegroundColor Gray
}
