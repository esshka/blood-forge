@echo off
setlocal
cd /d "%~dp0"
if not exist "Studio.exe" (
    echo Build Studio.exe with build.ps1 first.
    pause
    exit /b 1
)
if not exist "Sauron.pose" copy /Y "characters\Sauron.pose" "Sauron.pose" >nul
".\Studio.exe" --character "characters/Sauron.forge" --pose
if errorlevel 1 pause
