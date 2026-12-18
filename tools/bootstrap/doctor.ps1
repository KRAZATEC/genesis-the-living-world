#requires -Version 7
param([string]$EngineRoot = "$PSScriptRoot/../../.tools/godot")
$ErrorActionPreference = 'Stop'
try {
    if (!$IsWindows -or [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
        throw 'This probe requires Windows x64.'
    }
    if (!(Get-Command git -CommandType Application -ErrorAction Ignore)) { throw 'Add Git to PATH.' }
    git --version
    if ($LASTEXITCODE) { throw 'Repair Git.' }
    $editor = 'Godot_v4.7.2-stable_win64'
    $templates = 'editor_data/export_templates/4.7.2.stable'
    $checks = [ordered]@{
        '_sc_' = 'E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855'
        "$editor.exe" = 'AB1824F85BFD8E0E4128182C000C4003A3E042245B2967848D089B2A04B22424'
        "${editor}_console.exe" = 'C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643'
        "$templates/version.txt" = '38885C88F75ABBC797A1DB7559719800279A00CFB9FA8B2E2868A7F6F84BAD2E'
        "$templates/windows_debug_x86_64.exe" = '51498B72B3A237F882EBD7D1787F06A4BC1EAF0572DAAB93837ADCFD3CFDC107'
        "$templates/windows_release_x86_64.exe" = 'D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562'
    }
    foreach ($name in $checks.Keys) {
        $path = Join-Path $EngineRoot $name
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing $name" }
        if ((Get-FileHash -LiteralPath $path).Hash -ne $checks[$name]) { throw "Wrong SHA256 for $name" }
    }
    $version = & "$EngineRoot/${editor}_console.exe" --version
    if ($LASTEXITCODE -or $version -cne '4.7.2.stable.official.ed1daf0bf') { throw "Unexpected build $version" }
    Write-Output "PASS Godot $version and both Windows x64 templates"
} catch {
    [Console]::Error.WriteLine("FAIL $_ Check README and restore the pinned tools using setup.ps1.")
    exit 1
}
exit 0
