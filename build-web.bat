@echo off
rem Builds the game for the browser into server\web. The server shows it on its first page.
setlocal
cd /d "%~dp0"
if not exist build\web mkdir build\web
node tools\web\get_template.mjs || goto failed
"tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path client --export-release Web ..\build\web\index.html || goto failed
"tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path client -s ../tools/web/people.gd -- ../build/web || goto failed
node tools\web\pack.mjs || goto failed
if "%1"=="" pause
exit /b 0
:failed
echo BUILD FAILED
if "%1"=="" pause
exit /b 1
