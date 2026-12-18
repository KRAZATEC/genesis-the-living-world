# GENESIS • Performance and ecology engineering report

Windows 11 x64 · Godot 4.7.2.stable.official.ed1daf0bf · life-1.1.2 · no baseline Git commit

## Scope

This review supersedes the corresponding conclusions in the [initial engineering report](engineering-report.md). The local Windows QA build is unsigned, contains automated test entry points and has no distribution approval. Model changes are recorded in [ADR 0008](decisions/0008-density-and-timing.md). [QA guide and commands](qa-windows.md). No dependencies were installed. No previous save was converted, deleted or overwritten. The game intentionally starts with a separate manual slot, user://basin-1.1.2.json, because previous traces use different rules.

## Failure investigation

The [original soak](../artifacts/soak-645d69b4-6d0c-484f-b208-ca03920ead11.log) reached zero by the 15,000-tick sample. A hundred thousand empty or partially empty ticks cannot establish stability with a living population. The old test could pass even when all groups vanished. The new balanced-soak harness rejects the loss of any group every 100 ticks. It checks population accounting, energy, positions, live cap, stock and withdrawals. The external validator independently checks samples every thousand ticks and demands a final digest. No population floor, invulnerability or respawn was introduced.

| Revision | Observation | Decision |
|---|---|---|
| 1.0.1 | Seed 101 collapsed after an early peak | Introduce feeding reserves, satiety, lower upkeep, resource and prey limits on reproduction, delayed pairing and staggered senescence. |
| [1.1.0](../artifacts/soak-16c22448-5ecb-4ff6-bf51-123f270ddd12.log) | 227 grazers and 22 hunters survived to 100,000. Scavengers were gone by 96,000. | Permit a wider mate-only search for scavengers, earlier fallback feeding and more breeding room. |
| [1.1.1](../artifacts/soak-c7f7a44e-0c75-43c5-af78-3140b19eef83.log) | The strict test failed at 63,300 with 210 grazers, zero hunters and 31 scavengers. | Extend the same search to hunters. Change hunter breeding threshold to one per eight grazers. |

The fixes change simulated behaviour. Staggered decisions use a five-tick interval, so perception can lag by 0.4 seconds. All movement, stock transfers, death and reproduction checks still run on the authoritative 100 ms clock. The 64-candidate budget remains in force. Only compatible fertile partners are detected at the longer range. Food, attacks and parent debit still require physical proximity. Global breeding thresholds are simple calibration assumptions. These observations are about an artificial model only.

## Balanced survival gate

**PASS for seed 101 through tick 100,000 on life-1.1.2.** The [actual soak log](../artifacts/soak-2a27398c-1472-4c01-9a12-b5e7fe668e8d.log) completed in 628.377 seconds. The independent checker verified all 100 samples, the final digest, nonzero group counts and population balances. Final state 202 grazers, 26 hunters and 30 scavengers. Starting 300 plus 6,700 births minus 6,742 deaths equals 258 survivors. Minima over the thousand-tick samples were 163, 20 and 24 respectively. Maxima were 308, 39 and 45. No intervention or rescue was used. The complete state hash was eff29b2e9a91ff56afac00a75103066377214473bf748e33eb1ce2214d9e9946.

Godot static memory rose from 29,045,012 bytes at tick 1,000 to 39,643,992 at tick 100,000, approximately 36.5%. The lineage archive retained 7,000 entries by the end. This is a growing workload, so these figures cannot establish the specified stationary memory limit of 10%. The observed growth is a release risk. The 50,000 lifetime ID ceiling eventually blocks births. Do not extrapolate survival indefinitely, to untested seeds, to worlds without both parents or to stress presets.

The packaged release-template QA build also ran shorter 20,000-tick checks. [Seed 202](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/soak-f80cc9bf-089a-471c-ac9c-88a3266d469b/godot.log) ended at 230 grazers, 30 hunters and 34 scavengers with 1,503 births and 1,509 deaths. [Seed 303](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/soak-2c3c2b19-2bac-4c11-a5e6-9cda73b1e44d/godot.log) ended at 228, 29 and 33 with 1,510 births and 1,520 deaths. These two checks used the same founder counts and checked group survival and ledgers every hundred ticks. They do not establish the 100,000-tick outcome for those seeds.

## Tick timing

The [initial probe](../artifacts/timing-e0c945e4-c58a-48bc-85b5-3a7e0e6e55f3.log) and [final probe](../artifacts/timing-9d9c228c-a89c-45ab-8160-ee366399ea2b.log) instrumented the field, animal and publication functions for 400 ticks with the same seed and counts. These probes exclude command dispatch and other kernel bookkeeping. Their p95 times in milliseconds were 1.826 → 1.441 for fields, 32.432 → 4.654 for life, 9.764 → 1.987 for publication, and 42.383 → 6.872 overall. Percentiles are calculated independently and do not add. Host load varied. Decisions now use a different cadence. The difference cannot be attributed to one optimization.

The [isolated packaged benchmark](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/timing-8d70e973-24f6-4909-b6e2-b24e9e013aff/godot.log) used the public port for all 400 individual advances. Tick times were **3.227 / 6.385 / 8.972 ms at p50 / p95 / p99**. The p95 target of 8 ms passed for this one run. The final digest matched the editor fixture. Other seeds, loaded runs and sustained 2,000-animal workloads are not certified. The current live cap is 1,000.

## Editor graphics measurements

[Reference profile](../artifacts/basin-883f6f24-b2b8-45c3-98b1-87411b198eb5/profile/output.txt) and [revised profile](../artifacts/basin-851b586f-1d9e-4e09-8936-3751f9a9e922/profile/output.txt). Intel Core i5-1235U, Intel UHD, 7.69 GiB RAM, Windows 11, Vulkan Forward+, seed 101 and 300 founders. The editor repeated the 120-second camera orbit three times after a 30-second warm-up. The current medium tier uses a 1440 × 810 3D image at 1920 × 1080 output, full-resolution HUD, single shadow projection and no MSAA. High retains native 3D and 2× MSAA. The earlier medium tier used native resolution. These figures include the quality trade-off. They do not measure a same-image speedup.

| Pass | Frames | p50 / p95 / p99 ms | Ticks | Peak live / near | Peak draw calls |
|---|---:|---|---:|---|---:|
| 1 | 7,240 | 13.894 / 34.363 / 42.330 | 1,200 | 393 / 11 | 117 |
| 2 | 7,746 | 12.738 / 34.355 / 40.884 | 1,201 | 395 / 12 | 138 |
| 3 | 7,291 | 13.282 / 36.124 / 43.743 | 1,200 | 390 / 11 | 134 |

Peak video allocation estimate 168,504,896 bytes, previously 244,724,160. Peak static engine memory 107,421,010 bytes. The editor met the median frame-time target but missed p95 ≤25 ms in every pass. A prior attempt [lost its active world](../artifacts/basin-71195909-ff9a-4324-90d3-253cdabf3762/profile/godot.log) and was excluded. The editor harness now isolates the camera from navigation during profiling, guards against a disposed world and requires at least 1,190 ticks per trial. Its run exited zero. This verifies benchmark completion separately from meeting the speed budget. [Natural view](../artifacts/basin-c4cab581-32a6-4bbb-9a83-4cdcb5e290ec/1280x720/basin.png) and [density view](../artifacts/basin-c4cab581-32a6-4bbb-9a83-4cdcb5e290ec/1280x720/animals.png).

## Packaged Windows profile

The [unsigned release-template QA build](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/profile-cdea56a5-085f-4481-bb15-cc38857ad9e9/godot.log) used the same display resolution, scale, seed, founder counts and orbit timing. It was built before the editor-only benchmark guard was added. Each pass advanced exactly 1,200 ticks. The engine returned zero for its static-memory counter in this runtime, so no estimate is available from that counter.

| Pass | Frames | p50 / p95 / p99 ms | Peak living | Peak draws |
|---|---:|---|---:|---:|
| 1 | 5,915 | 17.601 / 36.009 / 45.766 | 393 | 117 |
| 2 | 6,438 | 15.933 / 35.896 / 44.991 | 395 | 138 |
| 3 | 6,586 | 15.528 / 34.670 / 43.292 | 390 | 134 |

**Graphics gate FAIL.** The first pass missed the 60 fps median target. All three exceeded the p95 budget. The result rules out editor overhead as the only cause. A CPU/GPU trace separating tick, instance uploads, shadow rendering, GPU wait and presentation is still required to assign the remaining stall cost. Do not lower the tick rate, remove simulated animals or certify a different quality tier silently.

## Regression results

Both PowerShell suites exited zero on the final model. Assertion counts include repetitions across runtimes. The editor and exported QA tests use unique preferences and checkpoint files. Some UI tests deliver focus notifications directly, including explicit suspension and recovery. The prior failed 1080p clock session is preserved [here](../artifacts/clock-974e821a-59d6-464a-80d2-a5d7e2164c9d/1920x1080/output.txt). It reported inactive camera and stopped clock. The precise external cause was not established.

| Suite | Headless | 1280 × 720 | 1920 × 1080 |
|---|---:|---:|---:|
| [Shell](../artifacts/shell-fab4eba9-954f-48ca-9234-998e38d65fce/) | 93 | 112 | 112 |
| [Reference and clock](../artifacts/clock-6cb5c832-8e0c-4d9b-aaad-816a19e3ef12/) | 255 + 28 | 35 | 35 |
| [Basin](../artifacts/basin-c4cab581-32a6-4bbb-9a83-4cdcb5e290ec/) | 124 + 91 | 102 | 102 |
| [World, life, checkpoints and biomes](../artifacts/life-8e6da33f-d5a5-4c58-a3c1-d66e6d16ac16/) | 54 + 38 + 58 + 77 | 104 | 104 |

Total 1,524 passed. Density was compared for all 16,384 cells. The UI clips its legend at four or more animals per cell. The new autosave test moves the due tick one step forward, verifies the actual checkpoint hash and checks that the scheduler sets another 3,000 ticks. At tick 257, [the checkpoint fixture](../artifacts/life-8e6da33f-d5a5-4c58-a3c1-d66e6d16ac16/checkpoint/output.txt) recorded 208,922 bytes, 437.183 ms to write and validate, and 306.042 ms to read. Synchronous saving can stall the interface. Tests cover paused saves, corruption, backup, replay, isolation and continuation. Full power loss, disk-full and concurrent writers remain untested.

[Independent restart and treatment evidence](../artifacts/persistence-e21fcbb9c1f249748035b5485237d98a/) passed. Two separate engine processes agreed at tick 30 and resumed to the uninterrupted tick-60 hash. All four treatments ran for 100 ticks over 101, 202 and 303. Their paired living-count differences were [0,0,0] for both drought and scarcity, [−3,−2,0] for arid plateau and [−3,−8,−3] for cold forest. Twenty-four records and 72 invalid variants passed schema expectations, ten content hashes matched and the three Python negative-test groups passed. The environment comparisons change terrain as well as climate.

### Longer paired trials

The [direct fixtures](../artifacts/life-8e6da33f-d5a5-4c58-a3c1-d66e6d16ac16/domain/output.txt) and [separate batch execution](../artifacts/life-8e6da33f-d5a5-4c58-a3c1-d66e6d16ac16/batch/output.txt) matched for all six 400-tick results. Each started with 230 grazers, 35 hunters and 35 scavengers. The seed-101 control repeat also matched. These runs overlapped a headless soak, so the timings below are loaded observations.

| Seed | Baseline births / deaths / living | Drought births / deaths / living | Difference | Baseline / drought p95 ms |
|---|---|---|---:|---|
| 101 | 53 / 30 / 323 | 16 / 30 / 286 | −37 | 16.733 / 12.750 |
| 202 | 59 / 31 / 328 | 19 / 30 / 289 | −39 | 14.069 / 11.697 |
| 303 | 60 / 34 / 326 | 24 / 34 / 290 | −36 | 11.472 / 12.433 |

Paired mean −37.33 individuals, median −37, sample variance 2.33 individuals squared, n=3. Reduced births account for most of the difference. Drought also affects the global breeding threshold through stock. These data are unsuitable for extrapolating to natural ecosystems.

## Native and package verification

- The [C++20 fixture](../native/model.hpp) covers stream advancement, biomass, seed draw and bounded withdrawal. [Debug](../artifacts/native-3db47784-c5a0-46e7-902c-591a4c19af26/Debug-tests.log) and [Release](../artifacts/native-3db47784-c5a0-46e7-902c-591a4c19af26/Release-tests.log) CTest passed two tests each with MSVC, strict floating point and warnings as errors. A missing trace is rejected and 4,096 generated records match Godot. The integer-return withdrawal helper was subsequently factored out of the dictionary wrapper, so the original comparison is recorded as an intermediate result.
- [Windows QA export](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/) includes [Debug](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/smoke-debug.log) and [Release](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/smoke-release.log) headless runs of 77 checks each. [Release hashes](../artifacts/windows-d2ce6474-50e5-4491-8a7c-97015cef78b5/release.sha256.json). A PowerShell flag split on the first export attempt was corrected by typing the argument array. A standalone script invocation on an early exported executable produced no result. The new packaged harness uses a QA-only entry point that requires a completion marker.
- [Final native rerun](../artifacts/native-c073b02e-96b1-4bfc-b6ce-64670a46c692/) passed both tests in each configuration after the withdrawal refactor. No GDExtension is loaded into the game. RNG and plant arithmetic parity do not establish parity for agents, reproduction, movement, weather, serialization or ordering. The existing GDScript model remains authoritative. Full native validation still requires a compatible adapter, a release gate review and end-to-end parity, sanitizer and scaling tests.

## Production decisions by phase

| Phase | Verdict | Outstanding gate |
|---|---|---|
| 00–03 | PASS for Windows development scope | Toolchain, shell, reference clock and procedural basin checks rerun. |
| 04–05 | PASS for tested workflows | Stable bounded survival for the reported run, observable parentage and deterministic trials. No guarantee of indefinite survival, balance across all starting mixes, or biological validity. |
| 06 | PARTIAL | Original procedural proxies remain. No production animation library, independent rig review, full gait and morphology capture matrix or occlusion signoff. |
| 07 | PARTIAL | Added density overlay and first-decision empty state. Resource editing, bookmarks, complete tutorial and remap coverage still pending. |
| 08 | PARTIAL | Added automatic save trigger and restart evidence. Outstanding large-history stalls, concurrent writer, power interruption, disk failure and legacy migration work. |
| 09 | FAIL | Performance budget and production art/audio checklist remain open. No two-hour interactive soak or subjective audio review. |
| 10 | PARTIAL | Standalone CMake/CTest code only. No native game kernel, 2,000-agent run, SCons adapter or certified API parity. |
| 11 | PARTIAL | All four paired preset paths supported. Canceled partial reports, immutable experiment records across all UI paths and larger distribution tests remain outstanding. |
| 12 | DEFERRED | No neural experiment or training. Utility-only control remains the default. No evidence for learned behaviour. |
| 13 | PARTIAL | Tested 512 m environments and paired data. Larger maps, reviewed environment art and migration modelling remain unverified. |
| 14 | FAIL | Frame-time and stationary memory gates unresolved. No complete hardware, ultrawide, physical controller, security or accessibility certification. |
| 15 | BLOCKED for RC | Local Windows QA binaries exist. No clean-machine installation, signed build, public license selection or Linux/macOS verification. |
| 16–17 | BLOCKED | Desktop release prerequisite unmet. Survivor, Documentary, web and mobile editions have no verified implementation or device builds. No store upload, signing, hosting or distribution. |

## Change inventory

Model and scheduling changes are in game/domain/life.gd, resources.gd, kernel.gd and game/ports/simulation_port.gd. Archive and continuation changes are in game/ports/archive.gd and checkpoint.gd. Rendering and inspection changes are in game/world/basin.gd, fauna.gd, terrain.gd, soil.gdshader, game/ui/field_panel.gd and content/manifest.json. Paired runs use game/ports/experiment.gd, game/ui/lab.gd, game/tests/batch.gd and tools/analyze.py. QA entry points are in game/boot.gd, game/export_presets.cfg and game/tests. New build and validation scripts live under tools. The isolated C++20 fixture is under native. No system-wide setup or external publication was performed.
