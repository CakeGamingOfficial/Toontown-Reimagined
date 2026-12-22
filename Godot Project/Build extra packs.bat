@echo off
rem Builds Toontown-clips.pck and Toontown-anims.pck for a release.
rem Do this first, then export Toontown.exe and Toontown.pck from Godot.
setlocal
set "GODOT=C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
set "TOOLS=%~dp0project-toontown\tools"
set "OUT=C:\Users\fukuy\Desktop\Toontown-Reimagined\release"
if not exist "%GODOT%" (
	echo Could not find Godot at:
	echo   %GODOT%
	echo Fix the GODOT line in this file, then try again.
	pause
	exit /b 1
)
echo Building the extra packs. This can take a few minutes...
echo.
"%GODOT%" --headless --path "%TOOLS%\packer" --script "%TOOLS%\pack_clips.gd"
if errorlevel 1 (
	echo.
	echo Something went wrong. The packs are not ready.
	pause
	exit /b 1
)
echo.
echo Done. Both packs are in:
echo   %OUT%
echo Next, export the Windows Desktop preset from Godot into that same folder.
pause
