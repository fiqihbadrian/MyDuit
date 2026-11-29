@echo off
title Nyalakan Emulator MyDuit
color 0A

net session >nul 2>&1
if %errorlevel% neq 0 goto ELEVATE
goto MAIN

:ELEVATE
echo.
echo  ==========================================================
echo   KLIK "YES" pada dialog UAC yang muncul sekarang
echo  ==========================================================
echo.
timeout /t 2 /nobreak >nul
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b

:MAIN
cls
echo.
echo  [1/3] Menjalankan driver aehd...
sc start aehd
echo.
echo  [2/3] Cek hardware acceleration...
"C:\Users\User\AppData\Local\Android\Sdk\emulator\emulator.exe" -accel-check
echo.
echo  [3/3] Menyalakan emulator...
start "" "C:\Users\User\AppData\Local\Android\Sdk\emulator\emulator.exe" -avd Medium_Phone_API_37.0 -no-snapshot-load -no-audio -netdelay none -netspeed full
echo.
echo  ==========================================================
echo   Selesai. Emulator sedang booting.
echo   BALAS "lanjut" DI CHAT.
echo  ==========================================================
echo.
pause
