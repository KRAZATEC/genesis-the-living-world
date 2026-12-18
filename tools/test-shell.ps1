#requires -Version 7
param([switch]$Graphics)
$ErrorActionPreference = 'Stop'
& "$PSScriptRoot/bootstrap/doctor.ps1"
if ($LASTEXITCODE) { exit 1 }
$root = (Resolve-Path "$PSScriptRoot/..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$out = (New-Item -ItemType Directory "$root/artifacts/shell-$([guid]::NewGuid())").FullName
Write-Output $out
function Invoke-ShellTest([string]$name, [string[]]$flags) {
    $dir = (New-Item -ItemType Directory "$out/$name").FullName
    $env:GENESIS_QA_DIR = $dir
    $result = & $editor --path "$root/game" --log-file "$dir/godot.log" @flags 2>&1
    $exitCode = $LASTEXITCODE
    $result | Set-Content "$dir/output.txt"
    $log = $result -join [Environment]::NewLine
    $result | Select-String 'SHELL_RESULT|WARNING|ERROR|FAIL' | Select-Object -First 16
    if ($exitCode -ne 0 -or $log -match 'ERROR:|WARNING:' -or ($name -ne 'import' -and $log -notmatch 'SHELL_RESULT checks=\d+ failures=0')) {
        throw "Inspect $dir/output.txt (exit $exitCode)"
    }
    Write-Output "PASS $name"
}
$prior = $env:GENESIS_QA_DIR
try {
    Invoke-ShellTest import @('--headless','--import')
    Invoke-ShellTest headless @('--headless','--quit-after','360','--','--verify')
    if ($Graphics) {
        foreach ($size in '1280x720','1920x1080') {
            Invoke-ShellTest $size @('--borderless','--resolution',$size,'--quit-after','360','--','--verify',$size)
        }
    }
} finally { $env:GENESIS_QA_DIR = $prior }
