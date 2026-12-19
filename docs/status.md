# Current status • Windows x64 engineering preview • life-1.1.3

**PARTIAL • 19 December 2026 • baseline 9e616fd** · [Full engineering report](native-report.md) · [Final measurements](gallery/optimized-results.txt) · [ADR 0010](decisions/0010-native.md)

- PASS for native debug and release loading, source-only fallback, 1,200 comparison ticks over five presets and independent checkpoint restoration. The reference and both native 100,000-tick runs produced the same digest with all groups surviving. Retired parents can no longer reproduce. Older saves stay separate.
- PASS for 1,757 editor checks, six CTest cases across configurations, MSVC ASan retirement fixtures, persistence, analysis, external cancellation and both packaged smoke tests. The release package passed 163 rendered UI checks. The three original skinned subjects have eight joints and ten clips apiece.
- PASS for 1080p medium frame timing on the tested machine. The three p95 results were 20.057, 17.825 and 18.415 ms, each below 25 ms. Every two-minute pass advanced 1,200 ticks.
- FAIL for the 8 ms single-tick p95 target. Final runs measured 12.199 and 11.974 ms. The next engineering gate is bridge and snapshot profiling plus close-range crowd stress on reference hardware.
- NOT RUN for clean-device certification, two-hour interactive use, full controller and accessibility review, distribution sign-off and non-Windows validation. Final art and sound approval remain open. No signed RC or post-v1 platform release.

## Prior Windows preview • life-1.1.2

**PARTIAL • 18 December 2026.** [Engineering report](preview-report.md) · [Test results](gallery/qa-results.txt) · [Historical results](preview-report.md) · [ADR 0009](decisions/0009-preview-recovery.md)

- PASS for 1,650 editor assertions across shell, reference, clock, terrain, life and checkpoint suites. Debug and release Windows QA builds passed 101 headless checks each. The paired analysis and restart suites passed. See the report for revision boundaries.
- PASS for 100,000 balanced ticks on seed 101. The digest matched the earlier run. Engine static allocation grew 3.30% compared with 36.5% previously. The archive still grows with lifetime births.
- FAIL for the full performance gate. The packaged 1× worker profile recorded 27.093, 27.690 and 21.065 ms frame p95. The repeat isolated tick test recorded 15.578 ms p95. Production and post-release gates remain open. No certification or public distribution.

---

# Previous status • life-1.1.2

**Overall PARTIAL. Windows development preview only.** [Engineering report and phase verdicts](remediation-report.md) · [QA and recovery guide](qa-windows.md) · [Model and timing decisions](decisions/0008-density-and-timing.md)

- **PASS** Seed 101 completed [100,000 balanced ticks](../artifacts/soak-2a27398c-1472-4c01-9a12-b5e7fe668e8d.log) with 202 grazers, 26 hunters and 30 scavengers, no manual additions or automatic rescue. The external validator confirmed all 100 samples and the digest. Two earlier calibrations lost a group. The new model uses a separate save slot. Previous development saves are preserved and incompatible.
- **PASS** `pwsh -NoProfile -File ./tools/test-basin.ps1 -Graphics` and `pwsh -NoProfile -File ./tools/test-life.ps1 -Graphics` passed 1,524 assertions combined. `test-persistence.ps1` verified a fresh process restart, four treatment comparisons and asset integrity. `test-native.ps1` verified 4,096 arithmetic cases in Debug and Release. `build-qa.ps1` built [local unsigned Windows x64 QA artifacts](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/), each passing 77 headless checks. These use the reference kernel.
- **PASS for one isolated tick run** Windows release-template p95 was 6.385 ms against 8 ms. Concurrent measurements missed the target. **FAIL for graphics** 1080p output, 75% linear 3D scale. The editor measured p95 34.355–36.124 ms, the packaged QA build 34.670–36.009 ms, against 25 ms. No stationary memory certification. Engine static memory grew about 36.5% during the living soak.
- **NOT RUN or BLOCKED** Full native integration, two-hour human interactive soak, production art and audio review, cross-platform and clean-machine qualification. Desktop RC, Survivor, Documentary and compatibility editions remain gated. No public distribution. Detailed evidence, previously failed runs, version boundaries and changed components are in the report.

---

# Earlier engineering status • Living world preview

17 December 2026 · Windows 11 x64 · Godot 4.7.2.stable.official.ed1daf0bf · no baseline commit

**PARTIAL overall. Production gate FAIL.** [Full engineering report](engineering-report.md) covers Phases 00–17. Earlier entries below are historical. The local game now includes autonomous creatures, bounded inheritance, instanced visuals, a field journal, Observer and Creator controls, local checkpoints, paired experiments, a live opening, procedural ambience and two experimental environments.

**Final regression PASS.** Both `pwsh -NoProfile -File ./tools/test-basin.ps1 -Graphics` and `pwsh -NoProfile -File ./tools/test-life.ps1 -Graphics` exited 0. Total 1,491 assertions including repeated checks across headless, 1280 × 720 and 1920 × 1080. The final [living world suite](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/) included 101 checks at each graphics size. A [separate process restart](../artifacts/restart-1e9128d502f946bb8edbf35285982df4-read.log) also matched the uninterrupted reference at tick 60. The [full results table](engineering-report.md#final-regression-evidence) lists the individual outputs.

- **PASS** 100,000 headless ticks with seed 101 and 300 founders. Extinct by the 15,000-tick sample. This leaves most of the soak empty. [Actual output](../artifacts/soak-645d69b4-6d0c-484f-b208-ca03920ead11.log).
- **PASS** 54 multi-environment checks over seeds 101, 202 and 303. [Map and continuation hashes](../artifacts/biomes-b29adea0-5da6-46a5-a9bc-be70a1e9bfd0.log). Six 400-tick paired batch hashes matched the independent simulation fixtures. Three replicates per arm, no scientific claims.
- **PASS** `python tools/verify-content.py artifacts/life-de01dc16-1469-469f-bc04-ed57739db78b/batch/output.txt` verified 10 source hashes, six configs and 18 invalid variants. Duplicate seed CLI invocation exited 2 as expected. [Checkpoint test](../artifacts/checkpoint-b4aa6e54-264a-4ca7-a63b-48e6a8ec22c2.log) passed 38 assertions including branch isolation.
- **FAIL** Performance. [1080p profile](../artifacts/basin-883f6f24-b2b8-45c3-98b1-87411b198eb5/profile/output.txt) with 300 founders measured p95 frames 83.529–86.321 ms versus 25 ms. Direct tick p95 exceeded 8 ms. Native migration deferred. No certification at 2,000 agents.
- **NOT RUN** Two-hour human interactive soak, native engine parity, release signing and clean machine certification, alternate operating systems and mobile devices. No release or publication.

See [ADR 0007](decisions/0007-life.md), [schema](../schemas/life-v1.schema.json), [controls and reproduction commands](../README.md), [asset sources](../content/manifest.json). Next gate requires profiling and remediation, completion of the visual and persistence review and another measured comparison before native or platform certification.

---

# Phase 03 • Procedural basin, environment and plant resources

17 December 2026 · Windows 11 x64 · Godot 4.7.2.stable.official.ed1daf0bf · no baseline commit

**Gate PASS for the local Phase 03 workflow.** Rendering on this Intel UHD system missed the proposed vertical-slice desktop budget. This remains a development preview. No Phase 04 work started.

## What to review

Launch GENESIS, select New world and use seed 101. Click terrain to inspect a cell, cycle biomass and moisture overlays, hold time, start drought and step once. Verify that the pending treatment becomes applied at the next tick. Compare Resource Scarcity or Climate Shift with the same seed. The amber probe remains a camera aid. [Controls](../README.md) · [ADR 0006](decisions/0006-basin.md) · [Basin schema](../schemas/basin-v1.schema.json)

## Verification

Final command `pwsh -NoProfile -File ./tools/test-basin.ps1 -Graphics`. It runs the earlier suites, then checks domain invariants and the basin UI. Logs and screenshots are local ignored files. Counts repeat shared assertions across environments.

| Test | Result |
|---|---|
| [Shell](../artifacts/shell-986648f4-0e63-4408-94f2-3d0cd0e09c6b/) and [clock](../artifacts/clock-110ea9ea-1a99-4085-9a61-014b6c868e7a/) | PASS doctor and import. Shell 83 / 100 / 100. Reference 255. Clock UI 26 / 33 / 33. UI counts follow headless, 720p, 1080p order. |
| [Basin domain](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/domain/output.txt) | PASS 124 checks of bounds, seeds, wet and dry habitats, accessibility, saturation, seed limits, uptake, conservation, climate, interventions and deterministic scheduling. |
| [Headless](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/headless/output.txt), [720p](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/1280x720/output.txt), [1080p](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/1920x1080/output.txt) | PASS 90 / 99 / 99. [Basin](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/1280x720/basin.png), [plant overlay](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/1920x1080/plants.png), [moisture and cell inspector](../artifacts/basin-eef581d4-d45b-4d08-b4de-d1587d46acb6/1280x720/moisture.png). |
| Schema and assets | PASS existing Python jsonschema 4.25.1 validator on five live records and 17 invalid variants, manifest SHA-256 checks and unchanged Phase 01–02 test hashes. |

### Model evidence

- Seven seeds including 0 and 9223372036854775807 produced distinct maps. Seed 101 regenerated hash `a0b2fdd2fce1f004281e822514cc17ff5b783e4dd29f976af7b35fd39c553548` with 5,098 reachable cells, 1,521 water cells and 143 accessible water edges counted by adjacent land cell.
- On seed 101, enabling drought at tick 10 gave **187,691.815 BU** at tick 210 versus **205,763.757 BU** untreated. Both started with identical geography and stock. The drought trace matched at 1× direct advancement and 5× scheduled advancement. This is a synthetic fixture, with no animal consumption or claim of real ecological validity.
- Checked all 16,641 unique rendered vertices and their shared edge normals. Maximum vertex deviation was 0.00000379 m, shared seam discrepancy zero. One interior vertical ray per patch gave a maximum sampled ground error of 0.00002754 m. Runtime tests also checked overlay and visibility changes against the headless model hash.
- The initial full suite failed a 1080p ray-selection assertion. An isolated retry passed. The original failure did not record window focus. The updated test explicitly exercises background suppression and foreground restoration, waits for physics dispatch and checks an additional known projected cell. The precise cause of the original intermittent miss remains unconfirmed.

## Measured profile

`pwsh -NoProfile -File ./tools/test-basin.ps1 -Profile` exited 0. [Raw profile](../artifacts/basin-7c4a0618-f963-485f-b4c0-75ca138e2f0c/profile/output.txt) and [working-set samples](../artifacts/basin-7c4a0618-f963-485f-b4c0-75ca138e2f0c/rss.csv). Intel Core i5-1235U, 7.69 GiB RAM, Intel UHD 32.0.101.7088, Vulkan 1.4.323 Forward+, 1920×1080 medium shadows. Editor runtime, seed 101, 1×, fixed orbit, no agents. After 30 s warm-up the camera repeated the same 120 s path three times in one continuously evolving world. Generation took 117.615 ms, staged loading 1.107 s before the first presented frame.

| Trial | Frames | Frame p50 / p95 / p99 (ms) | Ticks | Peak draws |
|---|---:|---|---:|---:|
| 1 | 3,999 | 29.715 / 34.026 / 55.843 | 1,200 | 86 |
| 2 | 4,146 | 28.574 / 33.276 / 40.753 | 1,200 | 96 |
| 3 | 4,240 | 28.331 / 32.020 / 34.154 | 1,200 | 102 |

Peak Windows process working set was 776,892,416 bytes (741 MiB), from PeakWorkingSet64 sampled separately. Engine static allocation peaked at 92,657,104 bytes. RenderingServer reported 242,671,360 bytes of video memory in use at peak, an engine estimate on a shared-memory GPU. Do not add these counters. Frame data measures elapsed frame intervals, without a CPU/GPU breakdown.

**Budget miss.** Median frame intervals correspond to about 34–35 fps. All p95 values exceeded 25 ms. The proposed medium desktop target is 60 fps on a stronger discrete GPU with 16 GB system memory. Recheck there and profile foliage and shadows before scaling. No model changes were made to improve graphics timings.

## Changes and limits

Added game/domain/{land,environment,resources}.gd, game/world/terrain.gd, soil, lake and foliage shaders, game/ui/field_panel.gd, game/tests/{basin_domain,basin_ui}.gd, generated UIDs, tools/test-basin.ps1, schema and ADR. Updated domain contract and kernel, simulation port, boot, wizard, basin and camera, README, content manifest, notices and status. Model basin-1 uses generator 1 and protocol version 1. No new plugin, global installation, commit or publication.

**NOT RUN or outside scope.** Physical gamepad, long soak, full quality-tier benchmark, native kernel, packaged distribution, save/load equivalence, cross-platform determinism and agent workloads. Moisture describes terrain, not simulated hydrology. Terrain generation is synchronous within one cancelable loading stage. The event log is bounded and in-memory. No Phase 03 functional blocker remains. Next review is Phase 04, autonomous proxy creatures and ecological survival.

---

# Phase 02 • Reference kernel, world clock and protocol (historical)

17 December 2026 · Windows 11 x64 · Godot 4.7.2.stable.official.ed1daf0bf · no baseline commit

**Gate PASS on the local Windows build.** The clock, command tests, live time controls and unchanged Phase 01 regression passed. No new runtime dependencies, plugins, third-party assets, staging, commits or publishing. The repository remains uncommitted. No Phase 03 implementation started.

## Review workflow

Launch GENESIS, choose New world, expand Advanced settings and choose a starting speed. Enter preview. The amber development probe follows interpolated clock snapshots. Hold time, move the camera and press Step +1 to advance 0.1 s. Resume time and cycle through 1×, 2×, 5× and 10×. The pause menu suspends the preview separately. See [controls and commands](../README.md).

## Final verification

Ran `pwsh -NoProfile -File ./tools/test-clock.ps1 -Graphics` with exit 0. The runner calls the Phase 01 suite, including the toolchain doctor and headless import. Godot ran on Intel UHD with Vulkan Forward+. No errors or warnings appeared in the final test logs. Counts include shared assertions repeated across environments.

| Suite | Observed result |
|---|---|
| [Phase 01 regressions](../artifacts/shell-c959a90c-3cba-4adb-a975-65502392b93b/) | PASS 83 headless, 100 at 1280×720, 100 at 1920×1080. Original game/tests/shell.gd SHA-256 remained 072b01753721ddee451a58cb74b2d12b1c2e32bba2d964a19aa851149854547f. |
| [Reference CLI](../artifacts/clock-b5bbce7b-565e-4350-bbab-effb211081b5/reference/output.txt) | PASS 255 checks, zero failures. Initial run passed 180, then added marker cap, ordering and boundary checks. |
| [Clock UI headless](../artifacts/clock-b5bbce7b-565e-4350-bbab-effb211081b5/headless/output.txt) | PASS 26 checks, including wizard speed, hold, stepping, camera availability, focus, overlay and disposal. |
| [720p clock UI](../artifacts/clock-b5bbce7b-565e-4350-bbab-effb211081b5/1280x720/output.txt) and [1080p clock UI](../artifacts/clock-b5bbce7b-565e-4350-bbab-effb211081b5/1920x1080/output.txt) | PASS 33 checks each. Exact window sizes and capture sizes verified. Inspected [held at 150% text](../artifacts/clock-b5bbce7b-565e-4350-bbab-effb211081b5/1280x720/held.png) and [running at 5×](../artifacts/clock-b5bbce7b-565e-4350-bbab-effb211081b5/1920x1080/running.png). |
| Schema and integrity | PASS. Existing Python jsonschema 4.25.1 Draft202012Validator.check_schema and validate on all seven PROTOCOL_EXAMPLES output records, three valid seed boundaries and 13 invalid variants. All three content manifest SHA-256 entries matched. |

The CLI uses `--headless --path game --script res://tests/reference.gd`. Unit tests cover finite and bounded inputs, decimal IDs, RNG vectors, duplicate rejection, ordered dispatch, event paging and eviction, immutable nested frames, lifecycle and clock debt. With 100 ticks due, a capped pump committed 16 and retained 84. Draining with zero additional time reached the same hash as direct advance. UI tests used synthetic inputs and actual engine frames.

Independent Python hashlib and modular arithmetic confirmed initial and tick-100 SHA-256 values for both seeds. Repeating seed 101 and changing speed gave the same state. [Trace details and RNG algorithm](decisions/0005-reference-clock.md).

| Seed and speeds | Tick 100 state hash |
|---|---|
| 101 at 1× twice, 2×, 5× and 10× | `264538422e09e4bae2b7d9f67cf68d5f906cbef0b5584b528183a7b2aa9a6d38` |
| 202 at 1× | `838ebb9669c248958fd1cdd719639294289a26d3d5abc4996e07b732011022fd` |

The 1080p capture showed tick 56, 5.6 simulated seconds and 4.92× measured against 5× requested. This is a short observation of a clock-only scene. No population performance claims. Logs and screenshots are local under ignored artifacts directories.

## Files, scope and limits

Added game/domain/{contract,kernel,stream}.gd, game/ports/simulation_port.gd, game/ui/clock_bar.gd, game/tests/{reference,clock_ui}.gd and corresponding UIDs, tools/test-clock.ps1, [clock-v1 schema](../schemas/clock-v1.schema.json) and ADR 0005. Updated boot.gd, ui/wizard.gd and world/basin.gd under game, the basin source hash in content/manifest.json, README and status. Model clock-1 uses schema version 1. Settings remain v1. Notices unchanged.

**NOT RUN or outside scope.** No save/resume equivalence, cross-build or cross-platform determinism, packaged Phase 02 export, physical controller test, soak or agent benchmark. The inert markers and configure command are test fixtures. Seeds affect stream states, not terrain or probe paths. The renderer consumes compact frames, not restorable checkpoints. No outstanding Phase 02 blocker. Next review is Phase 03, procedural basin, environment and resources.

---

# Phase 01 • Application shell and graybox (historical)

17 December 2026 · Windows x64 · Godot 4.7.2.stable.official.ed1daf0bf · no baseline commit

**Gate PASS for the local camera preview.** The Phase 00 doctor passed before implementation. Existing work was untracked on main. No additional dependencies, staging, commits or publishing. No Phase 02 work started.

## What to review

Run Launch GENESIS.cmd or use the [PowerShell instructions](../README.md). Skip the opening or let it finish, open New world, choose a preset, adjust advanced counts and enter the preview. Try free flight, orbit or follow, pause, change settings and return to the menu. Continue and Experiments are disabled. The seed and planned populations and speed do not create a simulation.

Added game/project.godot, boot.gd and boot.tscn, preferences.gd, config.gd, ui/{kit,landscape,options,wizard}.gd, world/{basin.tscn,basin.gd,camera.gd}, tests/shell.gd and Godot script UIDs under game. Added the launcher, tools/test-shell.ps1, [settings v1 and routing ADR](decisions/0004-shell.md) and [prototype manifest](../content/manifest.json). Updated README, notices and status. No domain schema or model version introduced.

## Verification

Final command `pwsh -NoProfile -File ./tools/test-shell.ps1 -Graphics` exited 0. The [local evidence directory](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/) is ignored by Git. Counts repeat shared assertions across environments.

| Check | Observed result |
|---|---|
| doctor.ps1 and Godot --headless --path game --import | PASS on pinned editor and templates, clean import |
| [Headless run](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/headless/output.txt) | PASS 83 checks, 0 failures. Dummy 64×64 viewport. |
| [1280×720](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1280x720/output.txt) | PASS 100 checks, 0 failures. [Wizard](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1280x720/wizard.png), [advanced](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1280x720/advanced.png), [loading](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1280x720/loading.png), [150% text](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1280x720/large.png) and [pause](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1280x720/pause.png). |
| [1920×1080](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1920x1080/output.txt) | PASS 100 checks, 0 failures. [Menu](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1920x1080/menu.png) and [basin](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/1920x1080/basin.png). |
| Godot console --path game --quit-after 260 | PASS [ordinary launch](../artifacts/shell-20ea739e-be61-4c23-b14b-488a003fbdc6/startup.log) exited 0 on Intel UHD, Vulkan 1.4.323 Forward+. |

Inspected runtime captures from both sizes. Checked menu navigation, keyboard activation and back, modal focus, skip and reduced motion, settings save/read/replace and corrupt-file fallback, remap conflict, master mute, seed boundaries, preset cycling, invalid population/speed/quality, typing context, cancellation and re-entry, camera modes, focus loss, cursor release, pause/resume and return confirmation. The preview used seed field 101. Its motion is visual only.

**Failures corrected during validation.** Sandbox import could not access user storage. Repeated with normal account access. Fixed crossing title illustration polygons, numeric JSON round trips, corrupt JSON logging, duplicated synthetic controller events and advanced-panel scrolling. The first 1080p request produced a 1920×1055 client area. Changed the runner to borderless windows and asserted exact size. Final runs emitted no errors or warnings.

**NOT RUN and limits.** Physical controller, live clipboard transfer, audible mix, double-click launcher interaction and extended manual play remain unverified. Tests used generated input events and UI signals. No soundtrack exists. The free camera clamps to the ground and bounds but can pass through decorative rim geometry. No packaged game, performance benchmark, deterministic replay, cross-platform or scientific claims. Phase 00 exports cover a blank probe only. No blocking Phase 01 failures remain.

**Launcher check PASS.** The machine-wide PATH lacked PowerShell 7. An initial Windows PowerShell check failed to resolve Get-FileHash. Switched the launcher to built-in .NET SHA-256 verification. Running `& '.\Launch GENESIS.cmd' --smoke` exited 0 and [logged Forward+ startup](../artifacts/launcher.log). This exercises the launcher with automatic quit. The full development test runner still requires PowerShell 7. All three manifest hashes and local documentation links passed validation.

Next review is Phase 02, the reference kernel, clock and command protocol. Awaiting instruction.

---

# Phase 00 • Engineering baseline (historical)

17 December 2026 · Windows x64 · initial directory empty · no baseline commit

**Gate PASS for local Windows development.** Verified a portable editor, import, blank project, Windows templates, exported runtimes and two rendering paths. No game project or production build exists. Phase 01 awaits review.

## Inventory and readiness

| Area | Result | Evidence and limits |
|---|---|---|
| Repository | PASS | Initial Get-ChildItem -Force empty, git status reported no repository. No README, settings, nested rules, tests, plugins or user changes. Restored source documents copied with identical SHA-256. Initialized main without staging, committing or publishing. |
| Host | PASS for probe | Windows 11 Home Single Language 10.0.26300, Intel Core i5-1235U 10 cores / 12 threads, 8,259,358,720 bytes RAM (7.69 GiB), Intel UHD 32.0.101.7088. CIM AdapterRAM does not establish dedicated VRAM. Below proposed desktop RAM and GPU baseline. |
| Required tools | PASS | PowerShell 7.7.0, Git 2.51.0.windows.1, Git LFS 3.7.0 available. Godot 4.7.2.stable.official.ed1daf0bf standard Windows x64, matching 4.7.2.stable templates. [4.7 listed as supported](https://docs.godotengine.org/en/stable/about/release_policy.html). |
| Optional tools | DETECTED | Python 3.14.2 in user account, Blender 5.3.1 via full path. VS 2022 Build Tools via vswhere, MSVC x64 19.44.35230, MSBuild 17.14.60.43110, CMake and CTest 3.31.6-msvc6, Ninja 1.12.1. No SCons on PATH or in checked Python. No optional packages installed. |
| Desktop graphics | PASS for blank viewport | Intel UHD, Vulkan 1.4.323 Forward+ and OpenGL 3.3.0 Compatibility. No game assets, controls, lighting or UI to evaluate. |
| Other platforms | NOT RUN | No Linux, signed macOS, web or mobile builds tested. |

## Verification record

PowerShell commands below ran from the repository root. See [setup and CLI](../README.md). The first restricted inventory could not access CIM, Python or GitHub. User-context checks succeeded via Get-CimInstance Win32_OperatingSystem/Processor/ComputerSystem/VideoController, python --version and Invoke-RestMethod against [official release metadata](https://api.github.com/repos/godotengine/godot-builds/releases/tags/4.7.2-stable). Git initially rejected mixed sandbox ownership. Preserved the empty sandbox metadata in ignored artifacts/empty-sandbox-git and initialized under the user account. No global trust changes.

| Command or check | Result | Observed |
|---|---|---|
| git status -suall, git diff --check, git check-ignore | PASS after ownership correction | New files untracked, no tracked diff. Tool binaries, artifacts, .env and .godot excluded. |
| ./tools/bootstrap/setup.ps1 -Archives ../EXILE/.tools | PASS | Existing cached archives read only. Both SHA-256 values matched upstream. Extracted only Windows files into ignored .tools/godot. A second setup with -Archives . rejected the occupied destination as intended. |
| ./tools/bootstrap/doctor.ps1 | PASS | Exit 0. Verified editor pair, marker, version file, both templates and exact version output. |
| ./tools/bootstrap/doctor.ps1 -EngineRoot ./artifacts/absent | PASS negative case | Exit 1, reported missing _sc_ and recovery guidance. |
| Initial blank launch | FAIL then fixed | Exit 1 in both modes. Engine.get_version_info().string includes "(official)". Corrected the exact assertion and reran cleanly. |
| ./tools/bootstrap/smoke.ps1 -Graphics | PASS twice | Headless import, editor boot and source launch passed. Debug and release exported, each printed GENESIS_PROBE 4.7.2-stable (official) headless forward_plus and exited 0. Both requested graphics modes confirmed in logs. Final script exit 0. |
| doctor.ps1 with corrupted _sc_ | PASS negative case | Exit 1, Wrong SHA256 for _sc_. |
| PowerShell Parser.ParseFile and Test-Json | PASS | Four scripts with zero parse errors. Manifest valid JSON. |
| pwsh -NoProfile -File ./tools/bootstrap/abi.ps1 | PASS after fix | Initial sandbox header dump reported user log access errors. User-context build loaded the DLL but import failed as Godot treated abi.obj as a mesh. Isolated intermediate files using .gdignore. Clean MSVC C++20 /W4 /WX build, import and startup printed GENESIS_ABI_SCENE and GENESIS_PROBE, exit 0. |

## Local evidence

[Final run directory](../artifacts/probe-a506dc99-101d-46e8-8bde-4908147944d2/) includes logs, stdout, stderr and unsigned executables. Debug 103,176,704 bytes and release 109,268,480 bytes, each with a 2,636 byte pack. [Forward+](../artifacts/probe-a506dc99-101d-46e8-8bde-4908147944d2/forward_plus.png) and [Compatibility](../artifacts/probe-a506dc99-101d-46e8-8bde-4908147944d2/gl_compatibility.png) captured at 640 × 360 from the source project. Inspected both first-run images, uniform gray as expected. Repeat SHA-256 matched per renderer. [Native loader log](../artifacts/abi-5c8266c4-3040-426f-9cb3-ee087b6b55ca/runtime.log) covers only the C interface. Evidence is local and ignored by Git.

## Decisions and remaining gates

New files include AGENTS.md, docs/blueprint.md and docs/prompts.md from supplied originals, this status, [engine](decisions/0001-engine.md), [authority](decisions/0002-simulation-authority.md) and [scope](decisions/0003-platform-scope.md) ADRs, README.md, THIRD_PARTY_NOTICES.md, .gitignore, .gitattributes, .editorconfig and tools/bootstrap (dependency lock, setup, doctor, smoke, blank fixture and ABI probe). No model, schema or content versions introduced.

- **NOT RUN** godot-cpp build, Terrain3D or other optional libraries. Upstream godot-cpp tag 10.0.1-stable lists extension_api-4-7.json. Native bindings require a future isolated SCons setup, actual ABI tests and measured need. No plugins required for Phase 01.
- **NOT RUN** interactive editor workflows, packaged GPU launch, UI/input, simulation determinism, persistence, performance or soak suites. Headless editor and exported launch results establish startup only. No seed, FPS or tick results exist. Plan separate baseline hardware profiling.
- **No outstanding Phase 00 blocker.** Next review is Phase 01 application shell and graybox. No later phase started. Project license remains an owner decision before distribution.
