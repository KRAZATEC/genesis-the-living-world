#requires -Version 7
$ErrorActionPreference = 'Stop'
& "$PSScriptRoot/doctor.ps1"
if ($LASTEXITCODE) { exit 1 }
$vs = & "${env:ProgramFiles(x86)}/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'No x64 MSVC toolset detected' }
Import-Module "$vs/Common7/Tools/Microsoft.VisualStudio.DevShell.dll"
Enter-VsDevShell -VsInstallPath $vs -SkipAutomaticLocation -DevCmdArguments '-arch=x64 -host_arch=x64'
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$dir = New-Item -ItemType Directory "$root/artifacts/abi-$([guid]::NewGuid())"
Write-Output $dir.FullName
Copy-Item "$PSScriptRoot/blank/*" $dir.FullName
Push-Location $dir.FullName
try {
    & $editor --headless --dump-gdextension-interface
    if ($LASTEXITCODE) { throw 'Header generation failed' }
    # Keep MSVC object files away from Godot's Wavefront OBJ importer.
    New-Item -ItemType Directory intermediate | Out-Null
    New-Item -ItemType File intermediate/.gdignore | Out-Null
    & cl.exe /nologo /std:c++20 /W4 /WX /LD /I. "$PSScriptRoot/abi.cpp" /Fo:intermediate/abi.obj /Fe:abi.dll
    if ($LASTEXITCODE) { throw 'MSVC probe build failed' }
    @'
[configuration]
entry_symbol="genesis_init"
compatibility_minimum="4.7"
[libraries]
windows.x86_64="res://abi.dll"
'@ | Set-Content abi.gdextension
    & $editor --headless --import 2>&1 | Set-Content import.log
    if ($LASTEXITCODE -or (Select-String 'ERROR:' import.log)) { throw 'Check import.log' }
    & $editor --headless --quit-after 60 2>&1 | Tee-Object -FilePath runtime.log
    if ($LASTEXITCODE -or (Select-String 'ERROR:' runtime.log) -or
        !(Select-String '^GENESIS_ABI_SCENE' runtime.log) -or
        !(Select-String '^GENESIS_PROBE' runtime.log)) { throw 'Extension startup failed' }
} finally { Pop-Location }
