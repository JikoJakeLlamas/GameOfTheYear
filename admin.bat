@echo off
rem Opens the admin page. The first time, it asks you to choose the admin login.
rem To change the password later: admin.bat reset
cd /d "%~dp0server"
if "%1"=="reset" (node src/set-admin.ts) else (node src/set-admin.ts --if-missing)
if errorlevel 1 (pause & exit /b 1)
start "Llama Town server" /min node src/main.ts
timeout /t 2 /nobreak >nul
start "" http://localhost:8787/admin
