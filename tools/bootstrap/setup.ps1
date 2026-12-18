#requires -Version 7
param([Parameter(Mandatory)][string]$Archives)
$ErrorActionPreference = 'Stop'
$root = Join-Path $PSScriptRoot '../../.tools/godot'
if (Test-Path $root) { throw "Keep existing $root intact. Run doctor or move the old installation aside." }
$lock = Get-Content "$PSScriptRoot/dependencies.json" -Raw | ConvertFrom-Json
$files = $lock.godot.archives.psobject.Properties
foreach ($file in $files) {
    $path = Join-Path $Archives $file.Name
    if ((Get-FileHash -LiteralPath $path).Hash -ne $file.Value) { throw "SHA256 mismatch for $path" }
}
New-Item -ItemType Directory "$root/editor_data/export_templates/4.7.2.stable" | Out-Null
New-Item -ItemType File "$root/_sc_" | Out-Null
foreach ($file in $files) {
    $zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path (Join-Path $Archives $file.Name)).Path)
    try {
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -cmatch '^templates/(windows_(debug|release)_x86_64\.exe|version\.txt)$') {
                $dest = "$root/editor_data/export_templates/4.7.2.stable"
            } elseif ($entry.FullName -cmatch '^Godot_v4\.7\.2-stable_win64(_console)?\.exe$') {
                $dest = $root
            } else { continue }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, "$dest/$($entry.Name)", $false)
        }
    } finally { $zip.Dispose() }
}
