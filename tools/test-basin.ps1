#requires -Version 7
param([switch]$Graphics,[switch]$Profile)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$out = (New-Item -ItemType Directory "$root/artifacts/basin-$([guid]::NewGuid())").FullName
Write-Output $out
if (!$Profile) {
    & "$PSScriptRoot/test-clock.ps1" -Graphics:$Graphics
} else {
    & "$PSScriptRoot/bootstrap/doctor.ps1"
}
if ($LASTEXITCODE) { throw 'Prerequisite failure' }

function Invoke-BasinCheck([string]$name, [string[]]$flags) {
    $dir = (New-Item -ItemType Directory "$out/$name").FullName
    $env:GENESIS_QA_DIR = $dir
    $result = & $editor --path "$root/game" --log-file "$dir/godot.log" @flags 2>&1
    $code = $LASTEXITCODE
    $result | Set-Content "$dir/output.txt"
    $result | Select-String 'BASIN_|ALIGNMENT|ERROR|WARNING' | Select-Object -First 20
    $log = $result -join [Environment]::NewLine
    if ($code -or $log -match 'ERROR:|WARNING:' -or $log -notmatch 'BASIN_(UI|DOMAIN)_RESULT checks=[1-9][0-9]* failures=0') {
        throw "Inspect $dir/output.txt"
    }
    if ($Profile -and ($result | Select-String 'BASIN_PROFILE').Count -ne 3) { throw 'Incomplete profile' }
}
$prior = $env:GENESIS_QA_DIR
try {
    if ($Profile) {
        Invoke-BasinCheck profile @('--borderless','--resolution','1920x1080','--quit-after','48000','--','--verify','--basin-ui','--profile-basin','1920x1080')
    } else {
        Invoke-BasinCheck domain @('--headless','--quit-after','2','--script','res://tests/basin_domain.gd')
        Invoke-BasinCheck headless @('--headless','--quit-after','360','--','--verify','--basin-ui')
        if ($Graphics) {
            foreach ($size in '1280x720','1920x1080') {
                Invoke-BasinCheck $size @('--borderless','--resolution',$size,'--quit-after','360','--','--verify','--basin-ui',$size)
            }
        }
    }
} finally { $env:GENESIS_QA_DIR = $prior }
