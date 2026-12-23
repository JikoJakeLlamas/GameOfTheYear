@echo off
rem Installs the test app on a phone connected by USB and starts it. The phone reaches the server through the cable.
setlocal
cd /d "%~dp0"
set ADB=tools\android\sdk\platform-tools\adb.exe
echo Waiting for a phone. Turn on USB debugging and accept the message on the phone...
"%ADB%" wait-for-usb-device
"%ADB%" install -r build\llama-town-test.apk
if errorlevel 1 (echo INSTALL FAILED & pause & exit /b 1)
"%ADB%" reverse tcp:8787 tcp:8787
if errorlevel 1 (echo Could not connect the phone to the server & pause & exit /b 1)
start "Llama Town server" /min /d "%~dp0server" node src/main.ts
timeout /t 2 /nobreak >nul
"%ADB%" shell monkey -p com.llamatown.dev -c android.intent.category.LAUNCHER 1 >nul
echo Llama Town is running on the phone. Keep the cable connected while playing.
pause
