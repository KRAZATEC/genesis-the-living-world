#requires -Version 7
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$engine = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$id = [guid]::NewGuid().ToString('N')
$out = (New-Item -ItemType Directory "$root/artifacts/persistence-$id").FullName
Write-Output $out
foreach ($op in 'write','read') {
    $log = "$out/$op.log"
    & $engine --headless --path "$root/game" --log-file $log --quit-after 2 --script res://tests/restart.gd -- $op $id
    if ($LASTEXITCODE -or (Select-String 'WARNING:|ERROR:' $log) -or !(Select-String "RESTART_$op" $log)) {
        throw "Restart check failed in $op"
    }
}
foreach ($preset in 1,2,3,4) {
    $file = "$out/pairs-$preset.txt"
    & $engine --headless --path "$root/game" --log-file "$out/pairs-$preset.log" --quit-after 2 --script res://tests/batch.gd -- '101,202,303' 100 $preset 2>&1 | Set-Content $file
    if ($LASTEXITCODE -or (Select-String 'WARNING:|ERROR:' $file)) { throw "Pair $preset failed" }
    & python "$root/tools/analyze.py" $file
    if ($LASTEXITCODE) {throw 'Analysis failed'}
    & python "$root/tools/verify-content.py" $file
    if ($LASTEXITCODE) {throw 'Record validation failed'}
}
& python "$root/tools/test_analysis.py"
if ($LASTEXITCODE) {throw 'Negative tests failed'}
