@echo off
if not exist "%~dp0selector.ps1" goto nofile
if not exist "%~dp0patch.ps1" goto nofile
if not exist "%~dp0run.ps1" goto nofile
rem The window is started already hidden. With "start", Windows Terminal could close it again at once.
set "DK_SEL=%~dp0selector.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell.exe -WindowStyle Hidden -ErrorAction Stop -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -STA -File ' + [char]34 + $env:DK_SEL + [char]34)"
if errorlevel 1 goto failed
exit /b 0
:failed
echo The window could not be opened. Please take a picture of this screen and tell us.
pause
exit /b 1
:nofile
echo Files are missing. Unzip the whole folder first, then run this file again.
pause
