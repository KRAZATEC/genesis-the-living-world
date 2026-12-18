@echo off
setlocal
cd /d "%~dp0"
set "EDITOR_PATH=.tools\godot\Godot_v4.7.2-stable_win64.exe"
powershell.exe -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; $file=[IO.File]::OpenRead($env:EDITOR_PATH); $hash=[Security.Cryptography.SHA256]::Create().ComputeHash($file); $file.Dispose(); if ([BitConverter]::ToString($hash).Replace('-','') -ne 'AB1824F85BFD8E0E4128182C000C4003A3E042245B2967848D089B2A04B22424') { exit 1 }"
if errorlevel 1 (
    echo Check README.md for setup and recovery.
    pause
    exit /b 1
)
if "%~1"=="--smoke" (
    start "" /wait "%EDITOR_PATH%" --path game --quit-after 15 --log-file "%CD%\artifacts\launcher.log"
    if errorlevel 1 exit /b 1
    exit /b 0
)
start "" "%EDITOR_PATH%" --path game
