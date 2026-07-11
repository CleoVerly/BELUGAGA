# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# run.ps1 — Belugaga Launcher (PowerShell)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
$Env:PATH = "C:\msys64\ucrt64\bin;C:\msys64\usr\bin;" + $Env:PATH
$Env:MLT_REPOSITORY = "C:\msys64\ucrt64\lib\mlt"
$Env:MLT_DATA = "C:\msys64\ucrt64\share\mlt"
$Env:MLT_PROFILES_PATH = "C:\msys64\ucrt64\share\mlt\profiles"

$exePath = ".\build\debug\bin\Belugaga.exe"

if (Test-Path $exePath) {
    Write-Host "[INFO] Menjalankan Belugaga Video Editor..." -ForegroundColor Cyan
    & $exePath
} else {
    Write-Host "[ERROR] Aplikasi Belugaga.exe belum di-build!" -ForegroundColor Red
}
