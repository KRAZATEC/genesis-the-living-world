#requires -Version 7
# Local runner for a pre-provisioned Windows x64 worker. Never uploads artifacts.
param([ValidateSet('reference','native','graphics','longevity')][string]$Suite='reference')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/..").Path
function Invoke-GenesisSuite([string]$script, [string[]]$options = @()) {
    & pwsh -NoProfile -File "$PSScriptRoot/$script.ps1" @options
    if ($LASTEXITCODE) {throw "$script failed"}
}
Push-Location $root
try {
    Invoke-GenesisSuite 'bootstrap/doctor'
    if ($Suite -eq 'reference') {
        Invoke-GenesisSuite 'test-reference'
        if (Test-Path game/bin/genesis.gdextension) {
            throw 'Run the reference suite from a checkout without generated game/bin bindings.'
        }
    } else {
        Invoke-GenesisSuite 'build-extension'
        Invoke-GenesisSuite 'test-native'
    }
    $flags = @()
    if ($Suite -eq 'graphics') { $flags += '-Graphics' }
    Invoke-GenesisSuite 'test-basin' $flags
    Invoke-GenesisSuite 'test-life' $flags
    Invoke-GenesisSuite 'test-persistence'
    Invoke-GenesisSuite 'test-cancel'
    if ($Suite -in 'graphics','native') {Invoke-GenesisSuite 'build-qa'}
    if ($Suite -eq 'longevity') {
        $editor = "$root/.tools/godot/Godot_v4.7.2-stable_win64_console.exe"
        $hashes = @()
        foreach ($backend in 'native','reference') {
            $log = "$root/artifacts/long-$backend-$([guid]::NewGuid()).log"
            & $editor --headless --path game --log-file $log --script res://tests/soak.gd -- 101 1000 $backend
            if ($LASTEXITCODE) {throw "$backend soak failed"}
            $expected = if ($backend -eq 'native') {'NATIVE true'} else {'NATIVE false'}
            if (!(Select-String -LiteralPath $log -Pattern "^$expected$")) {throw "$backend unavailable"}
            $result = & python tools/check_soak.py $log
            if ($LASTEXITCODE) {throw "$backend ledger failure"}
            Write-Output $result
            $hashes += ($result | ConvertFrom-Json).hash
        }
        if (!$hashes[0] -or $hashes[0] -ne $hashes[1]) {throw 'Long run divergence'}
    }
} finally { Pop-Location }
