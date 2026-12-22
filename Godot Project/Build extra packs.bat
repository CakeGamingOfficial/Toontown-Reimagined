@echo off
rem Builds Toontown-clips.pck and Toontown-anims.pck for a release.
rem Do this first, then export Toontown.exe and Toontown.pck from Godot.
rem No ( ) blocks here: the (x86) in Godot's folder would end one early.
setlocal
set "GODOT=C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
set "TOOLS=%~dp0project-toontown\tools"
if not exist "%GODOT%" goto nogodot
echo Building the extra packs. This can take a few minutes...
echo.
"%GODOT%" --headless --path "%TOOLS%\packer" --script "%TOOLS%\pack_clips.gd" -- %*
if errorlevel 1 goto failed
echo.
echo Done. Both packs are in the release folder:
echo   C:\Users\fukuy\Desktop\Toontown-Reimagined\release
echo Next, export the Windows Desktop preset from Godot into that same folder.
pause
exit /b 0

:nogodot
echo Could not find Godot at:
echo   "%GODOT%"
echo Fix the GODOT line in this file, then try again.
pause
exit /b 1

:failed
echo.
echo Something went wrong. The packs are not ready.
pause
exit /b 1
