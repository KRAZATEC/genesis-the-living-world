# Windows QA guide

Use PowerShell 7 at the repository root. All scripts create unique artifact directories. The project uses the existing pinned self-contained standard Godot 4.7.2 editor and its matching Windows templates. Python is required for offline analysis. The schema verification tool uses the previously installed jsonschema. The isolated C++ tests require the existing VS 2022 C++ build tools with CMake and CTest.

## Reproduce

```powershell
pwsh -NoProfile -File ./tools/test-basin.ps1 -Graphics
pwsh -NoProfile -File ./tools/test-life.ps1 -Graphics
pwsh -NoProfile -File ./tools/test-persistence.ps1
pwsh -NoProfile -File ./tools/test-native.ps1
pwsh -NoProfile -File ./tools/build-qa.ps1
```

The last command prints the directory for the two Windows QA builds and SHA-256 inventories. Keep each executable with its matching PCK. The release template here still contains QA scripts and the genesis_qa feature. It is an unsigned engineering binary. It does not have public distribution approval.

For a packaged timing run, supply that directory's name, including its windows- prefix. Run timings separately from compiling, other tests and heavy workloads. Keep the game foreground for rendered measurements. The application suspends the simulation when unfocused. Focus changes can invalidate a benchmark.

```powershell
$build = Read-Host 'QA build directory name'
pwsh -NoProfile -File ./tools/measure-qa.ps1 -Build $build -Test timing
pwsh -NoProfile -File ./tools/measure-qa.ps1 -Build $build -Test ui
pwsh -NoProfile -File ./tools/measure-qa.ps1 -Build $build -Test profile
pwsh -NoProfile -File ./tools/test-basin.ps1 -Profile
```

For the seed-101 stability run, check the completion hash and validate the log independently. Keep old logs for comparison. An incomplete run, extinction of any founder group or accounting error fails the balanced stability test.

```powershell
$log = "$PWD/artifacts/soak-$([guid]::NewGuid()).log"
& ./.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path game --log-file $log --quit-after 2 --script res://tests/soak.gd -- 101 1000
if ($LASTEXITCODE) { throw "Failed soak. Inspect $log" }
python tools/check_soak.py $log
```

## Local recovery and support

Use Archives for recovery and replay. For a manual backup, close the application and copy the entire project data directory under %APPDATA%/Godot/app_userdata/GENESIS - The Living World to a separate folder before making changes. Preserve the slot, .bak and companion files together. To revert to an earlier development build, keep its original model code, executable and PCK together with matching save files. An older save is intentionally isolated. No upgrade to a different model is attempted.

The QA build runs from its directory without an installer. Removing a local build does not uninstall the self-contained engine or delete saves. For an issue report, record the game model, engine version, seed, initial counts, preset, intervention tick and expected result. Include the relevant excerpt of the local Godot log or the artifact test output. Redact usernames, personal directories and any confidential data before sharing. Do not include full application data or private files by default.

## Outstanding qualification

The local editor and Windows QA exports exercise one physical Windows machine. A clean-machine run, distribution notices, installation and removal review, two-hour interactive soak and target-specific accessibility and platform validation remain release requirements. No other platform inherits these results.
