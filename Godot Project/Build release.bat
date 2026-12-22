@echo off
rem Builds everything for a release: Toontown.exe, Toontown.pck and the phase
rem files. Nothing has to be exported from Godot first.
rem No ( ) blocks here: the (x86) in Godot's folder would end one early.
setlocal
set "GODOT=C:\Program Files (x86)\Steam\steamapps\common\Godot Engine\godot.windows.opt.tools.64.exe"
set "PROJECT=%~dp0project-toontown"
set "TOOLS=%PROJECT%\tools"
set "RELEASE=C:\Users\fukuy\Desktop\Toontown-Reimagined\release"
if not "%~1"=="" set "RELEASE=%~1"
set "WORK=%RELEASE%\building"
if not exist "%GODOT%" goto nogodot
if exist "%WORK%" rmdir /s /q "%WORK%"
mkdir "%WORK%\export"
mkdir "%WORK%\done"
if not exist "%WORK%\done" goto failed

echo Step 1 of 4: exporting the game from Godot. This takes a few minutes...
"%GODOT%" --headless --path "%PROJECT%" --export-release "Windows Desktop" "%WORK%\export\Toontown.exe" > "%WORK%\export.log" 2>&1
if not exist "%WORK%\export\Toontown.exe" goto noexport
if not exist "%WORK%\export\Toontown.pck" goto noexport

echo Step 2 of 4: splitting it into phase files...
"%GODOT%" --headless --path "%TOOLS%\packer" --script "%TOOLS%\pack_phases.gd" -- "--from=%WORK%\export\Toontown.pck" "--out=%WORK%\done"
if errorlevel 1 goto failed

echo Step 3 of 4: checking them...
"%GODOT%" --headless --path "%TOOLS%\packer" --script "%TOOLS%\pack_phases.gd" -- --check "--out=%WORK%\done"
if errorlevel 1 goto failed

echo Step 4 of 4: moving them into the release folder...
move /y "%WORK%\export\Toontown.exe" "%RELEASE%\" >nul
if errorlevel 1 goto inuse
move /y "%WORK%\done\*.pck" "%RELEASE%\" >nul
if errorlevel 1 goto inuse
rem The two packs that the phase files replace.
if exist "%RELEASE%\Toontown-clips.pck" del "%RELEASE%\Toontown-clips.pck"
if exist "%RELEASE%\Toontown-anims.pck" del "%RELEASE%\Toontown-anims.pck"
rmdir /s /q "%WORK%"
echo.
echo Done. Upload everything in this folder to the GitHub release:
echo   %RELEASE%
if "%~2"=="" pause
exit /b 0

:nogodot
echo Could not find Godot at:
echo   "%GODOT%"
echo Fix the GODOT line in this file, then try again.
if "%~2"=="" pause
exit /b 1

:noexport
echo.
echo Godot could not export the game. The end of its log says:
echo.
powershell -NoProfile -Command "Get-Content -LiteralPath '%WORK%\export.log' -Tail 15"
echo.
echo The release folder still has the files from last time.
if "%~2"=="" pause
exit /b 1

:inuse
echo.
echo A file in the release folder is in use. Close the game and try again.
if "%~2"=="" pause
exit /b 1

:failed
echo.
echo Something went wrong. The release folder still has the files from last time.
if "%~2"=="" pause
exit /b 1
