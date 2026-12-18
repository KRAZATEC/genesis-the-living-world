#requires -Version 7
param([Parameter(Mandatory)][string]$Build,[ValidateSet('timing','soak','profile','ui')][string]$Test='timing',[ValidateRange(0,2147483647)][int]$Seed=101,[ValidateRange(1,1000)][int]$Blocks=1000)
$ErrorActionPreference = 'Stop'
if ($Build -notmatch '^windows-[a-f0-9-]{36}$') { throw 'Expected a local QA build name' }
$root = (Resolve-Path "$PSScriptRoot/..").Path
$path = "$root/artifacts/$Build"
$exe = "$path/release.exe"
foreach ($row in (Get-Content "$path/release.sha256.json" -Raw | ConvertFrom-Json)) {
    if ((Get-FileHash $row.Path).Hash -ne $row.Hash) { throw 'Changed QA build' }
}
$out = (New-Item -ItemType Directory "$path/$Test-$([guid]::NewGuid())").FullName
$env:GENESIS_QA_DIR = $out
Write-Output $out
$file = "$out/godot.log"
$flags = @('--log-file',$file)
if ($Test -in 'profile','ui') {
    $flags += @('--borderless','--resolution','1920x1080','--quit-after','48000','--','--verify')
    if ($Test -eq 'profile') { $flags += @('--basin-ui','--profile-basin') } else { $flags += '--life-ui' }
    $flags += '1920x1080'
} else {
    $flags += @('--headless','--quit-after','60','--','--verify','--benchmark',$Test,"$Seed","$Blocks")
}
$p = Start-Process -FilePath $exe -ArgumentList $flags -WindowStyle Hidden -WorkingDirectory $path -PassThru
$p.WaitForExit()
$log = Get-Content $file -Raw
Get-Content $file -Tail 6
$marker = @{profile='BASIN_UI_RESULT checks=\d+ failures=0';ui='BASIN_UI_RESULT checks=\d+ failures=0';soak='SOAK_DONE';timing='combined us';life='LIFE_RESULT checks=\d+ failures=0'}[$Test]
if ($p.ExitCode -or $log -match 'ERROR:|WARNING:' -or $log -notmatch $marker) { throw 'Missing result or runtime failure' }
if ($Test -eq 'profile' -and (Select-String '^BASIN_PROFILE ' $file).Count -ne 3) { throw 'Missing sample' }
