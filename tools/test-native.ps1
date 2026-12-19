#requires -Version 7
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
$out = (New-Item -ItemType Directory "$root/artifacts/native-$([guid]::NewGuid())").FullName
Write-Output $out
$editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
$trace = & $editor --headless --path "$root/game" --log-file "$out/godot.log" --quit-after 2 --script res://tests/native_trace.gd 2>&1
if ($LASTEXITCODE -or ($trace -join "`n") -match 'ERROR:|WARNING:') {throw 'Invalid reference trace'}
$trace | Where-Object { $_ -like 'TRACE *' } | ForEach-Object { $_.Substring(6) } | Set-Content -Encoding ascii "$out/trace.txt"
$vs = & "${env:ProgramFiles(x86)}/Microsoft Visual Studio/Installer/vswhere.exe" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) {throw 'No MSVC compiler'}
Import-Module "$vs/Common7/Tools/Microsoft.VisualStudio.DevShell.dll"
Enter-VsDevShell -VsInstallPath $vs -SkipAutomaticLocation -DevCmdArguments '-arch=x64 -host_arch=x64'
& cmake -S "$root/native" -B $out -G 'Visual Studio 17 2022' -A x64 | Set-Content "$out/configure.log"
if ($LASTEXITCODE) {throw 'Configuration failed'}
foreach ($mode in 'Debug','Release') {
    & cmake --build $out --config $mode 2>&1 | Set-Content "$out/$mode-build.log"
    if ($LASTEXITCODE) {throw "Build failed in $mode"}
    & ctest --test-dir $out -C $mode --output-on-failure | Tee-Object "$out/$mode-tests.log"
    if ($LASTEXITCODE) {throw "Parity failed in $mode"}
}
& "$out/Release/scale.exe" | Tee-Object "$out/scale.txt"
if ($LASTEXITCODE) {throw 'Scale fixture failed'}
if (Test-Path (Join-Path (Split-Path (Get-Command cl.exe).Source) 'clang_rt.asan_dynamic-x86_64.dll')) {
    Push-Location $out
    try {
        & cl.exe /nologo /std:c++20 /EHsc /fp:strict /fsanitize=address /Zi /Fe:memory.exe "$root/native/ecology_tests.cpp" /link /DEBUG
        if ($LASTEXITCODE) {throw 'ASan compilation failed'}
        & ./memory.exe | Tee-Object "$out/asan.txt"
        if ($LASTEXITCODE) {throw 'ASan failure'}
    } finally { Pop-Location }
} else {Write-Output 'NOT RUN MSVC ASan unavailable'}
