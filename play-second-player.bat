@echo off
rem Opens a second player on this PC, to try the shared town. Run play.bat first.
start "" "%~dp0tools\godot\Godot_v4.8-stable_win64.exe" --path "%~dp0client" -- --session=second
