#requires -Version 7
param([switch]$Graphics)
$ErrorActionPreference = 'Stop'
& "$PSScriptRoot/doctor.ps1"
if ($LASTEXITCODE) { exit 1 }
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$out = (New-Item -ItemType Directory "$root/artifacts/probe-$([guid]::NewGuid())").FullName
Copy-Item "$PSScriptRoot/blank" $out -Recurse
$project = "$out/blank"
Write-Output $out

function Invoke-ProbeStep([string]$label, [string[]]$arguments, [switch]$Run) {
    $lines = & $editor --path $project @arguments 2>&1
    $code = $LASTEXITCODE
    $lines | Set-Content "$out/$label.log"
    $log = $lines -join [Environment]::NewLine
    if ($code -or $log -match 'ERROR:' -or ($Run -and $log -notmatch 'GENESIS_PROBE')) {
        throw "$label failed ($code) $log"
    }
    Write-Output "PASS $label"
}
Invoke-ProbeStep import @('--headless','--import')
Invoke-ProbeStep editor @('--headless','--editor','--quit')
Invoke-ProbeStep source @('--headless','--quit-after','60') -Run
foreach ($kind in 'debug','release') {
    $exe = "$out/$kind.exe"
    Invoke-ProbeStep "export-$kind" @('--headless',"--export-$kind",'Windows Desktop',$exe)
    if (!(Test-Path "$out/$kind.pck")) { throw "Missing $kind pack" }
    $proc = Start-Process -FilePath $exe -ArgumentList '--headless','--quit-after','60' -WindowStyle Hidden -PassThru -RedirectStandardOutput "$out/$kind.stdout" -RedirectStandardError "$out/$kind.stderr"
    if (!$proc.WaitForExit(60000)) { $proc.Kill(); throw "$kind timeout" }
    if ($proc.ExitCode -ne 0 -or (Select-String 'ERROR:' "$out/$kind.stderr","$out/$kind.stdout") -or
        !(Select-String '^GENESIS_PROBE .* headless ' "$out/$kind.stdout")) { throw "Check $kind logs" }
    Write-Output "PASS $kind launch (exit $($proc.ExitCode))"
}
if ($Graphics) {
    foreach ($method in 'forward_plus','gl_compatibility') {
        Invoke-ProbeStep $method @('--rendering-method',$method,'--quit-after','60') -Run
        if (!(Select-String "Windows $method" "$out/$method.log")) { throw "Renderer fallback from $method" }
        Move-Item -LiteralPath "$project/frame.png" -Destination "$out/$method.png"
    }
}
