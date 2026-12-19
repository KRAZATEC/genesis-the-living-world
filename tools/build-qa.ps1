#requires -Version 7
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$out = (New-Item -ItemType Directory "$root/artifacts/windows-$([guid]::NewGuid())").FullName
Write-Output $out
& "$root/tools/bootstrap/doctor.ps1"
if ($LASTEXITCODE) { throw 'Provisioning gate' }
foreach ($kind in 'import','release','debug') {
    [string[]]$flags = if ($kind -eq 'import') { @('--import') } else { @("--export-$kind",'Windows QA',"$out/$kind.exe") }
    $lines = & $editor --headless --path "$root/game" --log-file "$out/$kind.log" @flags 2>&1
    $status = $LASTEXITCODE
    $lines | Set-Content "$out/$kind.txt"
    if ($status -or ($lines -join "`n") -match 'ERROR:|WARNING:') {
        $lines | Select-String 'ERROR:|WARNING:' | Select-Object -First 6
        throw "$kind failed"
    }
    if ($kind -ne 'import') {
        $files = @("$out/$kind.exe","$out/$kind.pck")
        $native = Test-Path "$root/game/bin/genesis.gdextension"
        if ($native) {
            $files += "$out/genesis-113-$kind.dll"
            Copy-Item "$root/native/GODOT_CPP_LICENSE.md" $out
        }
        Get-FileHash $files | Select-Object Hash,Path | ConvertTo-Json | Set-Content "$out/$kind.sha256.json"
        $env:GENESIS_QA_DIR = $out
        $p = Start-Process -FilePath "$out/$kind.exe" -WindowStyle Hidden -WorkingDirectory $out -PassThru -ArgumentList '--headless','--log-file',"$out/smoke-$kind.log",'--quit-after','600','--','--verify','--life-ui'
        if (!$p.WaitForExit(180000)) { throw "Smoke timed out, pid $($p.Id)" }
        $log = Get-Content -Raw "$out/smoke-$kind.log"
        if ($native -and $log -notmatch 'NATIVE true') { throw "Extension missing in $kind" }
        if ($p.ExitCode -or $log -match 'ERROR:|WARNING:' -or $log -notmatch 'BASIN_UI_RESULT checks=[1-9][0-9]* failures=0') { throw "Inspect smoke-$kind.log" }
        Write-Output "PASS $kind"
    }
}
