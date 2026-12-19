# GENESIS • Windows engineering review

19 December 2026 · baseline `9e616fd` · life-1.1.3 · [architecture decision](decisions/0010-native.md) · [final measurements](gallery/optimized-results.txt)

**Overall gate PARTIAL.** This is an offline Windows x64 preview. All three rendered trials met the 1080p medium frame budget. Both final isolated tick trials exceeded 8 ms at p95. The native implementation runs in both Windows QA exports. A source checkout runs on the reference implementation until the optional native build is installed. Prior [life-1.1.2 results](preview-report.md) are historical.

## Player and research changes

- Follow a grazer, hunter or scavenger to see the three new original rigs. [Dawncrest](gallery/species0.png) has a branching turquoise crest, [Emberstride](gallery/species1.png) has a striped back and [Tideback](gallery/species2.png) has a plated shell. Click any image in the [field guide](../README.md#field-guide) to inspect a real 720p capture.
- A retired individual can no longer initiate a birth during the same tick. The original native longevity run failed when its adapter tried to resolve that parent. The reference also allowed this pairing. Regression fixtures cover both sides. The corrected model has a new save slot. Keep older saves with the matching game version.
- The [offline explorer](gallery/explorer.html) and [100 samples](gallery/seed-101.csv) now use native seed 101. Select a population or stock series, drag through time and inspect the balance at any sample. The visible record includes the decline around ticks 91,000 and 97,000.
- GDScript continues to own the simulation port, weather, ordered commands, archives, historical records and views. The [portable core](../native/ecology.hpp) and [extension](../native/adapter.cpp) execute the ecology and growth batches. The [adapter](../game/ports/native_tick.gd) feeds the same recording and lineage code. No network service is needed to play.

## Long run and reproducibility

Balanced Basin, seed 101, 230 grazers, 35 hunters, 35 scavengers, no interventions. Both runs checked survival, energy, coordinates, accounting and consumption at 100-tick boundaries. The 100 thousand-tick samples match for tick, three group counts, births, deaths and standing biomass. The final state digests agree. A single long seed cannot establish stability for every seed or treatment.

| Metric | Extension | Reference |
|---|---:|---:|
| Ticks | 100,000 | 100,000 |
| Elapsed seconds | 319.273 | 782.352 |
| Engine static bytes, first sample | 29,244,270 | 29,118,842 |
| Engine static bytes, last sample | 29,822,698 | 29,753,882 |
| Peak sampled static bytes | 29,965,150 | 29,871,110 |
| Final populations | 168 / 21 / 25 | 168 / 21 / 25 |
| Sampled minima by group | 148 / 17 / 22 | 148 / 17 / 22 |

The ledger balances at 300 + 6,570 − 6,656 = 214. Final stock was 142,442,428 mBU. The common digest was `0faab3547debbefbce62ee1ba0b969d72570e0cca319a185472397e2c178a16b`. The runs overlapped other workloads. Elapsed times are descriptive. Static engine allocation excludes some native and driver memory. Lineage retention still grows within the 50,000 lifetime ID limit.

## Build and validation

Windows 11 x64, Core i5-1235U, Intel UHD Graphics, 7.69 GiB RAM, Forward+ Vulkan 1.4.323. Godot 4.7.2.stable.official.ed1daf0bf and verified matching Windows templates. VS 2022 Developer PowerShell 17.14.46, MSVC C++20 strict FP, godot-cpp 10.0.1-stable API 4.7, SCons 4.11.1, Python 3.14.2, Blender 5.3.1. See [pins](../tools/bootstrap/dependencies.json), [build requirements](../native/build-requirements.txt) and [notices](../THIRD_PARTY_NOTICES.md).

Run the following scripts with `pwsh -NoProfile -File` from the project root. Generated libraries, QA outputs and tool caches stay local.

| Command | Actual result |
|---|---|
| `tools/build-extension.ps1` | PASS on provisioned tools. Both variants checked, editor import and five native comparisons passed. Use `-Provision` on a new machine. Provisioning here was performed in separate steps. |
| `tools/test-reference.ps1` | PASS fresh project copy without DLLs or import cache, 134 headless checks. Native-only comparison returned expected exit 2. |
| `tools/test-native.ps1` | PASS 3/3 CTest cases per Debug and Release. Missing trace, Godot arithmetic trace and density/retirement cases. MSVC AddressSanitizer passed six retirement fixtures. UBSan and full extension instrumentation NOT RUN. |
| `tools/test-basin.ps1 -Graphics` | PASS shell 104/123/123, reference 255, clock 28/35/35, basin domain 124 and basin UI 91/102/102. Triplets represent headless, 720p and 1080p. Maximum seam discrepancy zero across 16,641 vertices. |
| `tools/test-life.ps1 -Graphics` | PASS biomes 54, checkpoint 47, life 74, UI 134/163/163. Three 400-tick drought pairs differed by −37, −39 and −36 living animals. Mean −37.33, sample variance 2.33. |
| `tools/test-persistence.ps1` | PASS independent write and restart, 4 treatments × 3 seeds × 2 conditions at 100 ticks, 24 schema records, 72 invalid variants, 12 source hashes, three GLBs and four Python analysis tests. |
| `tools/build-qa.ps1` | PASS unsigned release and debug exports, 134 headless UI checks each with native loaded. Local directory `windows-f3847bb1-5655-4b86-8fb5-fc7f2996fcee`. |

Native comparisons cover 1,200 ticks across all five presets. Each compares frames and metrics every tick plus complete checkpoint data and hashes every 50 ticks, including a tick-100 restoration. An early rotation discrepancy led to a shared table of host rotations. Numeric tolerances were never widened.

To reproduce the longevity check, run the pinned editor with `--headless --path game --log-file <absolute-log> --script res://tests/soak.gd -- 101 1000`. Append `reference` for the GDScript run. Run `python tools/check_soak.py <log>` for each. Keep the two logs separate.

## Art and animation

The [authoring source](../tools/author_creatures.py) generated three skinned GLBs in a dedicated Blender background process. [Catalog](../content/creatures.json) includes hashes, units and rights status. Dawncrest has 4,336 triangles, Emberstride 3,304 and Tideback 3,552. Each has eight joints and ten named clips. The verifier reads the GLB JSON chunks and checks triangle, joint and clip inventories. The Godot UI tests inspect imported skeletons and tracks.

The first captures showed gray skins. A shared vertex-color shader restored the authored palettes. Close models align to terrain slopes. Body size reflects mass and age. The pool limits active rigs to 10/30/60 by quality, with distance-based instancing and a slot reserved for selection. Interpolation caches endpoint height, numeric ID and scale. Motion reduction holds the pose. Gait and short reactions use simulation time. The turn clip is supplied but heading currently follows interpolated simulation direction. No per-foot skeletal IK or independent review of transitions, silhouettes, sound mix or all lighting conditions. Distribution terms and final art direction still require owner review.

## Performance methodology and first pass

The previous Windows [baseline](preview-report.md) recorded a repeat single-tick p95 of 15.578 ms. The first native package measured 4.585 / 7.282 / 8.874 ms and 6.621 / 10.678 / 13.328 ms for p50 / p95 / p99. Both 400-tick digests agreed. With the standard 30 s warm-up and three 120 s camera orbits, frame p95 was 29.481, 27.285 and 24.272 ms. Only the third met the 25 ms limit. The three presentation p95 values were 17.458, 16.597 and 11.533 ms. See the [first package logs](gallery/native-results.txt).

The follow-up changes track immutable trait totals and generation frequencies as agents enter and leave. Restoration clears and rebuilds these totals. Seven full recounts compare the five sums, five sums of squares and maximum generation against live records. The first test compared arrays of differing numeric element types and failed seven times. Exact per-value comparisons passed. No tolerance or model change was applied. Rendering now retains typed per-animal tracks across consecutive ticks, reuses prior endpoints and avoids recomputing stride history and converting every ID on every frame. Discontinuous frames rebuild from the previous published snapshot.

The C++ scale executable uses 10 warmups and 200 samples of the same all-sense seed-101 tick per size, with no births. This deliberately excludes bridge marshalling, whole-grid growth, snapshot publication and graphics. It ran under host contention. The extra sizes are synthetic core tests only. Interactive founder and population limits remain 300 and 1,000.

| Records | Core p50 ms | Core p95 ms | Peak inspected |
|---:|---:|---:|---:|
| 300 | 0.193 | 0.279 | 7 |
| 1,000 | 0.955 | 1.197 | 18 |
| 2,000 | 2.893 | 3.476 | 30 |
| 10,000 | 10.267 | 24.020 | 64 |

## Final packaged measurements

Use `tools/measure-qa.ps1 -Build windows-f3847bb1-5655-4b86-8fb5-fc7f2996fcee` with `-Test ui`, `-Test timing` twice and `-Test profile`. The final release UI passed 163 checks with the native extension loaded. The two timing runs and three orbits ran sequentially after other GENESIS tests exited. See [original output and executable, pack and DLL hashes](gallery/optimized-results.txt). The editor regression total is 1,757 assertions across configurations, including repeated checks at different resolutions. The combined Windows matrix driver was syntax-checked. Its constituent scripts ran separately.

**Frame budget PASS.** 1920 × 1080 medium, 75% linear 3D resolution with full-resolution interface, 300 founders, seed 101, 1×. Thirty seconds of warm-up preceded three two-minute orbits. Each met the 16.67 ms median and 25 ms p95 budgets. All seven continuity checks passed.

| Trial | Frames | Frame p50 / p95 / p99 ms | Presentation p95 ms | GPU p95 ms | Worker p95 ms | Ticks |
|---|---:|---:|---:|---:|---:|---:|
| 1 | 8,730 | 12.921 / 20.057 / 26.132 | 8.625 | 15.023 | 20.493 | 1,200 |
| 2 | 9,113 | 12.676 / 17.825 / 20.793 | 8.453 | 12.673 | 21.109 | 1,200 |
| 3 | 8,883 | 12.982 / 18.415 / 21.451 | 8.977 | 12.984 | 21.462 | 1,200 |

Peak population was 395. The orbit showed at most two near animals, so a crowd of close rigs still needs stress testing. Peak draw calls were 117 and peak video allocation was 132,492,096 bytes. The export returned zero for the engine static memory counter. Use editor samples for that measure. Worker timings include scheduling effects and overlap rendering. The camera benchmark does not measure 10× speed.

**Tick budget FAIL.** The 400 single-tick advances measured 9.750 / 12.199 / 13.035 ms and 8.837 / 11.974 / 14.022 ms at p50 / p95 / p99. Both p95 values exceeded 8 ms. The repeat was 23.1% lower than the previous model’s 15.578 ms repeat. Host contention varied, including between the two native packages. Timing differences cannot be attributed solely to code. The independent performance checker rejected the combined gate as intended. The next profiling target is time spent converting the per-agent arrays and publishing immutable dictionaries across the bridge.

**Long-run repeat PASS.** The final native build also reached 100,000 ticks with the same digest, ledger and group minima as the earlier native and reference runs. It took 829.163 s while overlapping builds and graphics tests. Static allocations at the first and final samples were 29,341,782 and 29,883,650 bytes, with 30,042,354 bytes at the sampled peak. The gallery retains the first native run’s timing and memory data.

## Phase and release disposition

| Phase | Verdict | Evidence and remaining requirements |
|---|---|---|
| 00–05 | PASS in tested scope | Pinned editor and templates, deterministic clock, generated land, resource ledger, decisions, inheritance and mortality regression suites. |
| 06–07 | PARTIAL | Original skinned near assets, camera follow, inspection, Journal, field guide, Observer and Creator. Art and motion sign-off, fuller morphology, event-specific timeline bookmarks and physical controller checks remain. |
| 08 | PARTIAL | Restart, backup, archive validation, branch and checkpoint parity passed. Filesystem fault injection and cross-version migration remain unqualified. |
| 09 | PARTIAL | Live opening and settings, graphics, audio routing and packaged checks. Subjective review and sustained interactive soak outstanding. |
| 10 | PARTIAL | Native integrated on this Windows host with exact parity in tested cases, worker comparison, missing-extension check and portable C++ harness. Bridge conversion costs remain. No 2,000-agent playable certification, standalone full-world C++ CLI or cross-platform equivalence claim. |
| 11 | PARTIAL | Control and treatment pairs, restart, schema and analysis. External cancellation via tools/test-cancel.ps1 returned the expected exit 1 after one complete run and five unfinished ticks. Large-sample distributions and extended calibration remain open. |
| 12 | DEFERRED | Optional neural policy remains disabled under the phase prompt. Utility decisions remain observable. |
| 13 | PARTIAL | Basin, plateau and forest are 512 m worlds. Longer-range migration, streamed large terrain and wider calibration remain. |
| 14 | PARTIAL | Seeded profiles, recovery and automated UI checks on one below-reference host. No two-hour interactive session, full input/accessibility review, long accelerated-speed matrix or dedicated reference GPU. |
| 15 | BLOCKED | Local unsigned Windows QA only. The installed templates cover Windows x64. Clean-device installation, Linux validation, macOS hardware, distribution terms, third-party release notices and release approval are outstanding. |
| 16–17 | BLOCKED | Optional Survivor, Documentary, web and mobile work depends on the desktop release gate. No device, storefront or compatibility claims. |

## File and risk ownership

Runtime changes cover game/domain, game/ports, game/world and game/creatures. Tests and tooling live under game/tests, native and tools. Content catalogs, dependency notices, [Windows reproduction and recovery](qa-windows.md), ADR 0010, gallery and status accompany the change. Retain the earlier save directory and matching executable when switching versions.

Engineering owns remaining latency, bridge allocation, fault injection and stress coverage. Art and audio review own gait, silhouette, lighting and mix checks. QA owns controller, low/high preset, hardware and long interactive validation. The project owner must decide distribution terms and approve the release scope. No release, public upload, installer, signing or tag was created.
