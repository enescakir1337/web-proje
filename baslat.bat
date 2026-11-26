@echo off
title 66 Vizite PHP Sunucusu

echo ===================================================
echo    66 Vizite - PHP Backend Baslatiliyor
echo ===================================================
echo.

set PHP_BIN=php
where php >nul 2>&1
if %ERRORLEVEL% EQU 0 goto :START_SERVER

rem winget ile kurulan PHP 8.3 (PATH yenilenmemis terminallerde de calisir)
for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\PHP.PHP.8.3_*") do (
    if exist "%%D\php.exe" (
        set "PHP_BIN=%%D\php.exe"
        goto :START_SERVER
    )
)

if exist "C:\laragon\bin\php\php-8.3.30-Win32-vs16-x64\php.exe" (
    set "PHP_BIN=C:\laragon\bin\php\php-8.3.30-Win32-vs16-x64\php.exe"
    goto :START_SERVER
)

if exist "C:\xampp\php\php.exe" (
    set "PHP_BIN=C:\xampp\php\php.exe"
    goto :START_SERVER
)

echo [HATA] Sistemde PHP bulunamadi!
echo Lutfen Laragon veya PHP yolunu kontrol edin.
pause
exit /b 1

:START_SERVER
echo [1/3] PHP Calistirici: %PHP_BIN%
echo [2/3] MySQL kontrolu ve kurulum...
"%PHP_BIN%" backend\database\kurulum.php
if %ERRORLEVEL% NEQ 0 (
    echo [HATA] MySQL kurulumu basarisiz. MySQL sunucusunun calistigindan emin olun.
    pause
    exit /b 1
)
echo [3/3] Sunucu aciliyor: http://localhost:8000 (ve Ag uzerinden telefon erisimi)
echo.
echo Tarayici aciliyor...
echo Sunucuyu durdurmak icin bu pencereyi kapatabilirsiniz.
echo ===================================================
echo.

start http://localhost:8000
"%PHP_BIN%" -S 0.0.0.0:8000 -t frontend backend\router.php
pause
