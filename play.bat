@echo off
rem Starts the local server (minimised window) and the game.
start "Llama Town server" /min /d "%~dp0server" node src/main.ts
timeout /t 2 /nobreak >nul
start "" "%~dp0tools\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0client"
