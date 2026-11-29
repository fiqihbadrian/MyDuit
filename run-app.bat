@echo off
title MyDuit - Flutter Run
color 0B

set PUB_CACHE=D:\dev\cache\pub
set GRADLE_USER_HOME=D:\dev\cache\gradle
set ANDROID_HOME=C:\Users\User\AppData\Local\Android\Sdk
set ANDROID_SDK_ROOT=%ANDROID_HOME%
set JAVA_HOME=D:\dev\jdk17
set PATH=D:\dev\flutter338\flutter\bin;D:\dev\jdk17\bin;%ANDROID_HOME%\platform-tools;%PATH%

echo ==========================================================
echo   MyDuit - menjalankan app di emulator
echo ==========================================================
echo.

echo [1/3] Cek emulator...
"%ANDROID_HOME%\platform-tools\adb.exe" devices | findstr "emulator"
if errorlevel 1 (
    echo.
    echo   Emulator belum nyala. Menyalakan...
    sc query aehd | findstr RUNNING >nul
    if errorlevel 1 (
        echo   [!] Driver aehd belum jalan. Jalankan start-emulator.bat dulu.
        pause
        exit /b 1
    )
    start "" "%ANDROID_HOME%\emulator\emulator.exe" -avd Medium_Phone_API_37.0 -no-snapshot-load -no-audio -netdelay none -netspeed full
    echo   Menunggu emulator boot...
    "%ANDROID_HOME%\platform-tools\adb.exe" wait-for-device
    :waitboot
    for /f "tokens=*" %%b in ('"%ANDROID_HOME%\platform-tools\adb.exe" shell getprop sys.boot_completed') do set BOOT=%%b
    if not "%BOOT%"=="1" (
        timeout /t 3 /nobreak >nul
        goto waitboot
    )
)

echo.
echo [2/3] Menjalankan MyDuit...
echo.
cd /d D:\Fiqih\MyDuit
call D:\dev\flutter338\flutter\bin\flutter.bat run -d emulator-5554

echo.
echo ==========================================================
echo   App berhenti. Tekan tombol apa saja untuk menutup.
echo ==========================================================
pause
