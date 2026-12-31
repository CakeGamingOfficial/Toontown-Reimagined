@echo off
setlocal
set CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe
set ROOT=%~dp0
set OUT=%ROOT%bin
if not "%~1"=="" set OUT=%~1
if not exist "%OUT%" mkdir "%OUT%"
"%CSC%" /nologo /target:winexe /optimize+ %~2 /out:"%OUT%\ToontownLauncher.exe" /win32icon:"%ROOT%..\assets\logo.ico" /win32manifest:"%ROOT%app.manifest" /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Net.Http.dll /r:System.Web.Extensions.dll /r:System.IO.Compression.dll /r:System.IO.Compression.FileSystem.dll /resource:"%ROOT%..\assets\logo.png",logo.png /resource:"%ROOT%..\assets\logo.ico",logo.ico /resource:"%ROOT%..\assets\scene_main.jpg",scene_main.jpg /resource:"%ROOT%..\assets\scene_experimental.jpg",scene_experimental.jpg /resource:"%ROOT%..\assets\pie.png",pie.png /resource:"%ROOT%..\assets\theme.mp3",theme.mp3 /resource:"%ROOT%..\assets\LilitaOne.ttf",LilitaOne.ttf /resource:"%ROOT%..\assets\ImpressBT.ttf",ImpressBT.ttf "%ROOT%Program.cs" "%ROOT%Services.cs" "%ROOT%Look.cs" "%ROOT%Extras.cs" "%ROOT%Care.cs" "%ROOT%MainForm.cs"
if errorlevel 1 exit /b 1
echo Built %OUT%\ToontownLauncher.exe
