@echo off
rem Launch Bloomworks. Pass "test" to run the headless check and tests first: play.bat test
cd /d "%~dp0"
set GODOT=%LOCALAPPDATA%\Programs\Godot\bin\godot.cmd

if /i "%~1"=="test" (
	call "%GODOT%" --headless --path . --quit
	for %%t in (test_factory test_structures test_town) do (
		echo == %%t
		call "%GODOT%" --headless --path . -s res://tests/%%t.gd
	)
	pause
)

start "" "%GODOT%" --path .
