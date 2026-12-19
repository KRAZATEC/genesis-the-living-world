#requires -Version 7
# Import from source with no generated extension, cache or user save data copied.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$out = (New-Item -ItemType Directory "$root/artifacts/reference-$([guid]::NewGuid())").FullName
$game = (New-Item -ItemType Directory "$out/game").FullName
Write-Output $out
Get-ChildItem "$root/game" -Force | Where-Object { $_.Name -notin '.godot','bin','export_credentials.cfg' } |
    Copy-Item -Destination $game -Recurse
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$env:GENESIS_QA_DIR = $out
& $editor --headless --path $game --log-file "$out/import.log" --import 2>&1 | Set-Content "$out/import.txt"
if ($LASTEXITCODE -or (Select-String 'WARNING:|ERROR:' "$out/import.txt")) {throw 'Source import failed'}
& $editor --headless --path $game --log-file "$out/reference.log" --quit-after 600 -- --verify --life-ui
$log = Get-Content "$out/reference.log" -Raw
if ($LASTEXITCODE -or $log -match 'ERROR:|WARNING:' -or $log -notmatch 'NATIVE false' -or
    $log -notmatch 'BASIN_UI_RESULT checks=[1-9][0-9]* failures=0') {throw 'Reference smoke failed'}
& $editor --headless --path $game --log-file "$out/missing.log" --script res://tests/native_parity.gd 2>&1 | Set-Content "$out/missing.txt"
if ($LASTEXITCODE -ne 2 -or !(Select-String 'Native extension missing' "$out/missing.txt")) {throw 'Missing extension went unnoticed'}
Write-Output 'PASS reference and absent extension detection'
