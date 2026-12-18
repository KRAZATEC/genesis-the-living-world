#requires -Version 7
param([switch]$Graphics)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$out = (New-Item -ItemType Directory "$root/artifacts/clock-$([guid]::NewGuid())").FullName
Write-Output $out
& "$PSScriptRoot/test-shell.ps1" -Graphics:$Graphics
if ($LASTEXITCODE) { throw 'Shell regressions failed' }

function Invoke-ClockCheck([string]$name, [string[]]$flags) {
    $dir = (New-Item -ItemType Directory "$out/$name").FullName
    $env:GENESIS_QA_DIR = $dir
    $lines = & $editor --path "$root/game" --log-file "$dir/godot.log" --quit-after 360 @flags 2>&1
    $code = $LASTEXITCODE
    $lines | Set-Content "$dir/output.txt"
    $log = $lines -join [Environment]::NewLine
    if ($code -or $log -match 'ERROR:|WARNING:') {
        $lines | Select-Object -First 20
        throw "Inspect $dir/output.txt"
    }
    if ($name -eq 'reference') {
        $line = $lines | Where-Object { $_ -like 'REFERENCE_RESULT *' }
        if (!$line) { throw 'No reference test result' }
        $result = $line.Substring(17) | ConvertFrom-Json
        if ($result.failures.Count -or !$result.checks -or $result.traces.Count -ne 6) { throw 'Incomplete reference suite' }
        Write-Output "PASS reference $($result.checks) checks"
    } else {
        if ($log -notmatch 'CLOCK_UI_RESULT checks=[1-9][0-9]* failures=0') { throw "Missing successful UI result in $dir" }
        $lines | Select-String 'CLOCK_UI_RESULT'
    }
}
$prior = $env:GENESIS_QA_DIR
try {
    Invoke-ClockCheck reference @('--headless','--script','res://tests/reference.gd')
    Invoke-ClockCheck headless @('--headless','--','--verify','--clock-ui')
    if ($Graphics) {
        foreach ($size in '1280x720','1920x1080') {
            Invoke-ClockCheck $size @('--borderless','--resolution',$size,'--','--verify','--clock-ui',$size)
        }
    }
} finally { $env:GENESIS_QA_DIR = $prior }
