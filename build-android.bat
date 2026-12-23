@echo off
rem Builds build\llama-town-test.apk. Test builds only: it is signed with a throwaway debug key.
setlocal
cd /d "%~dp0"
if not exist build mkdir build
"tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path client --export-debug Android ..\build\llama-town-test.apk
if errorlevel 1 (echo BUILD FAILED & pause & exit /b 1)
echo Built build\llama-town-test.apk
if "%1"=="" pause
