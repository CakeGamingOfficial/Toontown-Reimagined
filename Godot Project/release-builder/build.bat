@echo off
rem Makes "Build release.exe" in the folder above, with the compiler that comes
rem with Windows. Only needed after ReleaseBuilder.cs changes.
setlocal
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
set "HERE=%~dp0"
set "ART=%HERE%..\..\launcher\assets"
set "OUT=%HERE%..\Build release.exe"
if not "%~1"=="" set "OUT=%~1"
"%CSC%" /nologo /target:winexe /optimize+ %~2 /out:"%OUT%" /win32icon:"%ART%\logo.ico" /win32manifest:"%HERE%app.manifest" /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll /r:System.Web.Extensions.dll /resource:"%ART%\logo.png",logo.png /resource:"%ART%\logo.ico",logo.ico /resource:"%ART%\ImpressBT.ttf",ImpressBT.ttf "%HERE%ReleaseBuilder.cs" "%HERE%Publishing.cs"
if errorlevel 1 exit /b 1
echo Built %OUT%
