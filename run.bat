@echo off
REM ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
REM run.bat — Belugaga Launcher
REM ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
REM Script untuk menjalankan Belugaga dengan me-load DLL dari 
REM MSYS2 (Qt6, MLT, FFmpeg) tanpa perlu mengubah sistem Windows.

set "MSYS2_BIN=C:\msys64\ucrt64\bin;C:\msys64\usr\bin"
set "PATH=%MSYS2_BIN%;%PATH%"

set "MLT_REPOSITORY=C:\msys64\ucrt64\lib\mlt"
set "MLT_DATA=C:\msys64\ucrt64\share\mlt"
set "MLT_PROFILES_PATH=C:\msys64\ucrt64\share\mlt\profiles"

set "EXE_PATH=build\debug\bin\Belugaga.exe"

if not exist "%EXE_PATH%" (
    echo [ERROR] Aplikasi Belugaga.exe tidak ditemukan di %EXE_PATH%.
    echo Pastikan proses build via CMake sudah selesai.
    pause
    exit /b 1
)

echo [INFO] Menjalankan Belugaga Video Editor...
start "" "%EXE_PATH%"
