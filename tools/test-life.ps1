#requires -Version 7
param([switch]$Graphics)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$out = (New-Item -ItemType Directory "$root/artifacts/life-$([guid]::NewGuid())").FullName
Write-Output $out
function Invoke-LifeCheck([string]$name,[string[]]$flags,[string]$pattern) {
    $dir = (New-Item -ItemType Directory "$out/$name").FullName
    $env:GENESIS_QA_DIR = $dir
    $lines = & $editor --path "$root/game" --log-file "$dir/godot.log" @flags 2>&1
    $code = $LASTEXITCODE
    $lines | Set-Content "$dir/output.txt"
    $log = $lines -join [Environment]::NewLine
    $lines | Select-String 'RESULT|ERROR|WARNING' | Select-Object -First 8
    if ($code -or $log -match 'ERROR:|WARNING:' -or $log -notmatch $pattern) {
        throw "Inspect $dir/output.txt"
    }
}
$prior = $env:GENESIS_QA_DIR
try {
    Invoke-LifeCheck biomes @('--headless','--quit-after','2','--script','res://tests/biomes.gd') 'BIOME_RESULT checks=[1-9][0-9]* failures=0'
    Invoke-LifeCheck checkpoint @('--headless','--quit-after','2','--script','res://tests/checkpoint.gd') 'CHECKPOINT_RESULT checks=[1-9][0-9]* failures=0'
    Invoke-LifeCheck domain @('--headless','--quit-after','2','--script','res://tests/life.gd') 'LIFE_RESULT checks=[1-9][0-9]* failures=0'
    $success = 'BASIN_UI_RESULT checks=[1-9][0-9]* failures=0'
    Invoke-LifeCheck headless @('--headless','--quit-after','480','--','--verify','--life-ui') $success
    if ($Graphics) {
        foreach ($size in '1280x720','1920x1080') {
            Invoke-LifeCheck $size @('--borderless','--resolution',$size,'--quit-after','480','--','--verify','--life-ui',$size) $success
        }
    }
    Invoke-LifeCheck batch @('--headless','--script','res://tests/batch.gd','--','101,202,303','400','2') '"complete":true'
    & python "$PSScriptRoot/analyze.py" "$out/batch/output.txt" "$out/domain/output.txt"
    if ($LASTEXITCODE) { throw 'Analysis failed' }
} finally { $env:GENESIS_QA_DIR = $prior }
