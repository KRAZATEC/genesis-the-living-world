#requires -Version 7
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$token = [guid]::NewGuid().ToString('N')
$out = (New-Item -ItemType Directory "$root/artifacts/cancel-$token").FullName
Write-Output $out
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$log = "$out/output.txt"
$flags = @('--path',"`"$root/game`"",'--headless','--log-file',"`"$out/godot.log`"",'--script',
           'res://tests/batch.gd','--','101,202,303','1000','2',$token)
$p = Start-Process $editor -ArgumentList $flags -WindowStyle Hidden -PassThru -RedirectStandardOutput $log -RedirectStandardError "$out/errors.txt"
$deadline = [datetime]::UtcNow.AddMinutes(2)
while (!$p.HasExited -and [datetime]::UtcNow -lt $deadline) {
    if (Select-String -LiteralPath $log -Pattern '^REPLICATE ') {break}
    Start-Sleep -Milliseconds 100
}
$marker = Select-String -LiteralPath $log -Pattern '^CANCEL_FILE (.+)$'
if (!$marker -or $p.HasExited) {throw 'Missing live cancellation channel'}
$file = [IO.Path]::GetFullPath($marker.Matches[0].Groups[1].Value.Trim())
$expected = [IO.Path]::GetFullPath((Join-Path ([Environment]::GetFolderPath('ApplicationData')) "Godot/app_userdata/GENESIS - The Living World/cancel-$token"))
if ($file -ne $expected) {throw "Unexpected cancellation directory. Inspect $log"}
$stream = [IO.File]::Open($file,[IO.FileMode]::CreateNew)
$stream.Dispose()
if (!$p.WaitForExit(90000)) {throw 'Cancel timed out'}
Move-Item -LiteralPath $expected -Destination "$out/consumed-token"
$line = Select-String -LiteralPath $log -Pattern '^EXPERIMENT (.+)$'
if (!$line -or $p.ExitCode -ne 1 -or (Select-String 'ERROR:|WARNING:' $log,"$out/errors.txt")) {throw 'Unexpected batch result'}
$report = $line.Matches[0].Groups[1].Value | ConvertFrom-Json
if (!$report.canceled -or $report.complete -or $report.completed_runs -lt 1 -or $report.completed_runs -ge 6 -or $report.rows.Count -ne $report.completed_runs) {
    throw 'Invalid partial report'
}
Write-Output "PASS CLI canceled, $($report.completed_runs) completed runs, $($report.unfinished_ticks) unfinished ticks"
