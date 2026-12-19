#requires -Version 7
param([switch]$Provision)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
Push-Location $root
try {
    & ./tools/bootstrap/doctor.ps1
    if ($LASTEXITCODE) { throw 'Engine check failed' }
    $python = '.tools/native-env/Scripts/python.exe'
    $cpp = '.tools/godot-cpp'
    if ($Provision) {
        if (!(Test-Path $cpp)) {
            git clone --depth 1 --branch 10.0.1-stable https://github.com/godotengine/godot-cpp.git $cpp
            if ($LASTEXITCODE) { throw 'Binding checkout failed' }
        }
        if (!(Test-Path $python)) {
            python -m venv .tools/native-env
            if ($LASTEXITCODE) { throw 'Python environment failed' }
        }
        & $python -m pip install --disable-pip-version-check --no-deps --only-binary=:all: --require-hashes -r native/build-requirements.txt
        if ($LASTEXITCODE) { throw 'SCons provisioning failed' }
    }
    if (!(Test-Path $python) -or !(Test-Path $cpp)) { throw 'Run with -Provision first.' }
    if ((git -C $cpp rev-parse HEAD) -ne '7d69bf214ce5f4bd2a75ce9047f606bdd536e679') { throw 'Wrong binding commit' }
    if (git -C $cpp status --porcelain --untracked-files=no) {throw 'Unexpected tracked edits to bindings'}
    if ((& $python -c 'import SCons; print(SCons.__version__)') -ne '4.11.1') {throw 'Unexpected SCons version'}
    foreach ($mode in 'debug','release') {
        & $python -m SCons -C $cpp -j3 platform=windows arch=x86_64 api_version=4.7 "target=template_$mode" disable_exceptions=no build_profile=../../native/profile.json
        if ($LASTEXITCODE) {throw "Binding compilation failed for $mode"}
        & $python -m SCons -C native "mode=$mode"
        if ($LASTEXITCODE) {throw "Adapter compilation failed for $mode"}
    }
    New-Item -ItemType Directory game/bin -Force | Out-Null
    foreach ($mode in 'debug','release'){
        Copy-Item -LiteralPath ".tools/bridge/genesis-$mode.dll" -Destination "game/bin/genesis-113-$mode.dll"
    }
    Copy-Item native/genesis.gdextension game/bin
    $editor = '.tools/godot/Godot_v4.7.2-stable_win64_console.exe'
    $out = (New-Item -ItemType Directory "artifacts/extension-$([guid]::NewGuid())").FullName
    Write-Output $out
    & $editor --headless --path game --log-file "$out/import.log" --import
    if ($LASTEXITCODE -or (Select-String 'ERROR:|WARNING:' "$out/import.log")) {throw 'Import failed'}
    & $editor --headless --path game --log-file "$out/parity.log" --script res://tests/native_parity.gd
    if ($LASTEXITCODE -or (Select-String 'ERROR:|WARNING:' "$out/parity.log") -or !(Select-String 'NATIVE_PARITY_OK' "$out/parity.log")) {
        throw 'Do not use this build. Close Godot and move game/bin outside game to restore the reference implementation.'
    }
} finally {Pop-Location}
