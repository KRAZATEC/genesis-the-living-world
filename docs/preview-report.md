# GENESIS • Windows preview engineering review

Godot 4.7.2.stable.official.ed1daf0bf · Windows 11 x64 · life-1.1.2 · working tree without a baseline commit

**Verdict — PARTIAL.** This is an offline development build for the tested machine. The [previous engineering report](remediation-report.md) describes the baseline. [ADR 0009](decisions/0009-preview-recovery.md) documents storage, input compatibility, art trade-offs and recovery. No new dependencies or signing credentials were used. No distribution license has been selected. The percentage in the earlier conversation was an estimate. There is no weighted plan from which to compute a defensible new percentage.

## What changed for players

- The five-step field guide follows actual tracking, Journal, layer, selection and clock actions. Journal can skip or restart it. Completion persists separately from world files. Session bookmarks can return to a living animal or its death record. They do not seek in time.
- A Creator can mark a plant donor, choose another cell and move 1 BU on the next tick. Invalid payloads and Observer edits are rejected. At commit, lack of stock or space leaves both cells unchanged. Tests cover receipt codes, replay, branch creation and conservation.
- Settings now covers eight more keyboard actions including clock and field shortcuts. Older preferences are read into a new version without overwriting the source file.
- Animals have distinct horns, flank markings or a ridged shell. Near movement uses travel-based strides, terrain contact, head, tail and rest poses. Tracking starts closer to the animal. Followed creatures have generated spatial footsteps and action calls with captions. [Grazer](gallery/species0.png), [hunter](gallery/species1.png), [scavenger](gallery/species2.png). I inspected the three initial captures and corrected the hunter's ring intersecting the hillside. The revised hunter capture shows a complete ring. These are procedural preview animals. The gallery captures are from the final life test suite. Still images cannot verify the entire gait cycle.
- Autosave now detaches the captured state and writes it on a worker. A per-slot reservation protects the temporary file and backup. The UI waits for outstanding writes on exit. The old manual slot is preserved when saving a branch.
- The lab freezes its reported data and preserves results after an invalid retry. Stop run retains completed rows for explicitly partial exports. The Python analyzer reads UI JSON as well as CLI output. It rejects incomplete reports and invalid species counts. A canceled run contributes no partial metrics to the analysis.

## Long-run evidence

The [100,000-tick test](gallery/seed-101.csv) used Balanced Basin seed 101, 230 grazers, 35 hunters and 35 scavengers. The editor loaded the compact lineage implementation before subsequent UI and Creator additions. The test used no interventions. It checked the ledgers and survival every 100 ticks. The independent checker accepted all 100 thousand-tick samples. The previous and new final digests were identical.

| Measure | Result |
|---|---|
| Population at tick 100,000 | 202 grazers, 26 hunters, 30 scavengers |
| Lowest sampled counts | 163, 20, 24 respectively |
| Population ledger | 300 + 6,700 births − 6,742 deaths = 258 |
| Engine static bytes at 1,000 / 100,000 | 29,024,535 / 29,980,999 |
| Peak sampled engine bytes | 30,084,155 |
| Growth over sampled interval | 3.30% versus 36.5% previously |
| Elapsed time | 1,559.954 s under variable load, including concurrent tests |
| State SHA-256 | eff29b2e9a91ff56afac00a75103066377214473bf748e33eb1ce2214d9e9946 |

This is a substantial reduction in retained memory for this workload. It does not demonstrate stationary process RSS, indefinite survival or general stability across starting conditions. The simulation still retains one entry per lifetime ID. A later run can exhaust its 50,000-entry capacity. The desktop interactive two-hour soak is outstanding.

## Tests and reproducibility

Commands are relative to the project root in PowerShell 7. Use the pinned console executable under .tools/godot for Godot commands. The [portable evidence extract](gallery/qa-results.txt) contains selected result lines. Full logs and builds, including historical artifact paths in earlier reports, remain local. Tests use their own user data paths. Graphics and headless assertion counts include repeats.

| Command or suite | Actual result |
|---|---|
| `pwsh -NoProfile -File tools/test-basin.ps1 -Graphics` | PASS. [Shell](gallery/qa-results.txt) 104 headless and 123 at each of 720p and 1080p. [Clock](gallery/qa-results.txt) 255 reference, 28 headless and 35 at each resolution. [Terrain](gallery/qa-results.txt) 124 domain, 91 headless and 102 at each resolution. |
| `pwsh -NoProfile -File tools/test-life.ps1 -Graphics` | PASS. [Life](gallery/qa-results.txt) 54 biome, 47 checkpoint, 66 domain, 101 headless UI and 130 at each resolution. Includes four checks of worker isolation, retained debt, pause and disposal. |
| `pwsh -NoProfile -File tools/test-persistence.ps1` | PASS. [Restart and treatment reports](gallery/qa-results.txt) matched across processes at tick 30 and after continuing to tick 60. All four preset runs passed, 24 config records, 72 malformed variants, ten content hashes and three Python test groups. |
| `--headless --path game --script res://tests/soak.gd -- 101 1000` with an explicit log path, then `python tools/check_soak.py LOG_PATH` | PASS for tested seed, duration and workload above. |
| `pwsh -NoProfile -File tools/build-qa.ps1` | PASS. Verified editor and Windows template hashes. Local [debug](gallery/qa-results.txt) and [release](gallery/qa-results.txt) templates each passed 101 headless UI checks. Keep the matching PCK beside its executable. |
| `pwsh -NoProfile -File tools/measure-qa.ps1 -Build windows-9d68954b-0fe4-421d-9d6c-5773743f213c -Test timing` | FAIL against the 8 ms p95 budget. [400 single-tick advances](gallery/qa-results.txt) measured p50 16.514 ms, p95 36.644 ms and p99 62.078 ms. A repeat measured 9.245 / 15.578 / 19.413 ms respectively. The digest matched the direct seed-101 control. |

The two editor suites total 1,650 assertions across their recorded runs. The 257-tick [checkpoint test](gallery/qa-results.txt) measured 209,625 bytes, 312.750 ms for synchronous write and validation, 250.623 ms to read and restore under load. Autosave tests compare against the captured hash after stepping the live world. Reservation tests exercise an occupied lock. A true concurrent two-process race, device failure, power cut and disk-full recovery were not simulated. A restricted-context attempt failed preference, automatic and manual save checks. The same test with user data access passed 98 checks at that revision.

The direct 400-tick controls and CLI drought runs matched their paired hashes for seeds 101, 202 and 303. The differences in final living individuals were −37, −39 and −36. The mean was −37.33, median −37 and sample variance 2.33 individuals squared. The 100-tick comparisons gave [0, 0, 0] for scarcity and drought, [−3, −2, 0] for arid and [−3, −8, −3] for cold forest. These tiny samples describe the artificial model. Environmental comparisons also change the landscape.

## Graphics and responsiveness

The first diagnostic run failed. The driver fell back from mailbox to enabled V-Sync and the third pass advanced only 1,091 ticks under concurrent load. The precise cause of the shortfall was not established. That configuration was replaced. The revised build uses a 90 fps ceiling with V-Sync off. The trade-offs include possible tearing, reduced shadow resolution and simpler plants.

A packaged trial before moving ticks off the display thread recorded p95 frame times of 33.083, 30.220 and 30.605 ms. Clock processing on frames with ticks took 22.475–27.125 ms at p95. The model now uses one writer at 1× with a frozen presentation view. Explicit commands, pause and saves synchronize. Accelerated time retains the synchronous batch path. Direct CLI runs still use the reference model.

**Final packaged profile — FAIL on two of three frame tails.** Run `pwsh -NoProfile -File tools/measure-qa.ps1 -Build windows-9d68954b-0fe4-421d-9d6c-5773743f213c -Test profile` with the local QA output. The procedure uses 30 s of warm-up and three 120 s orbits, seed 101, 300 founders, 1920 × 1080 medium and 75% linear world resolution. Intel Core i5-1235U, Intel UHD Graphics, 7.69 GiB RAM, Vulkan 1.4.323, Forward+. Host contention varied considerably. This is below the blueprint's reference desktop specification.

| Pass | Frames | p50 / p95 / p99 frame ms | Ticks | p95 worker ms | p95 viewport GPU ms |
|---|---:|---|---:|---:|---:|
| 1 | 7,223 | 15.638 / 27.093 / 35.227 | 1,200 | 39.540 | 15.105 |
| 2 | 7,207 | 15.689 / 27.690 / 33.579 | 1,201 | 36.515 | 15.599 |
| 3 | 8,046 | 14.269 / 21.065 / 30.361 | 1,201 | 29.136 | 15.023 |

Each pass met the median 60 fps budget. Only pass 3 met the 25 ms frame p95 budget. The harness passed all seven continuity checks. The clock's main-thread portion on publishing frames measured below 1 ms at p95. Worker elapsed time includes scheduling interruptions. Worker samples do not include synchronous catch-up ticks. Presentation work still reached 18.959 ms at p95. CPU and GPU stages overlap and their percentiles must not be added. The exported process returned zero for engine static memory. Peak reported video allocation was 129,826,752 bytes. Test results do not establish compliance on other machines or at 2,000 animals.

## Delivery and remaining phase gates

| Phases | State | Evidence or remaining work |
|---|---|---|
| 00–05 | PASS in tested Windows scope | Doctor, import, shell, terrain, clock, survival and inheritance regressions passed. |
| 06–07 | PARTIAL | New poses, movement, tracking, field guide, session bookmarks, overlays and keyboard controls. Procedural art review, full morphology and lighting matrix, event-specific timeline bookmarks and physical controller validation remain open. |
| 08 | PARTIAL | Save isolation, backup, checkpoint replay and branch tests passed. Capture cost and fault testing remain. |
| 09 | FAIL | Two frame-time misses, tick budget, subjective audio and art review, and interactive soak remain open. |
| 10 | PARTIAL | Native arithmetic parity work remains isolated. The reference game has no GDExtension or 2,000-agent support. The native suite was not repeated in this pass. |
| 11 | PARTIAL | Matched runs, UI cancellation, frozen reports and analysis checks passed. External CLI cancellation and large replicate distributions still need validation. |
| 12 | DEFERRED | Utility policy remains the baseline. No neural training or inference claim. |
| 13–14 | PARTIAL / FAIL | Three experimental environments at 512 m. Larger maps, migration, performance and broader device validation are outstanding. |
| 15 | BLOCKED for release | Unsigned Windows QA only. Linux, clean-machine, license and signing gates remain open. |
| 16–17 | BLOCKED | Survivor, Documentary, web and mobile expansions depend on desktop release readiness. No device certification or store publishing. |

The most important remaining implementation work is reducing simulation time and presentation costs while retaining the reference hashes. The remaining release decisions require suitable hardware, external review and explicit distribution terms.

## File inventory

The core changes are under game/domain (life, contract, resources, kernel), game/ports (simulation port, checkpoint, archive, experiment), game/world (terrain, fauna, soundscape), game/ui (field panel, clock, Journal, settings, lab), boot, preferences and project settings. Tests and analysis live in game/tests and tools. The procedural source manifest was refreshed. README links to the portable gallery, CSV, local chart and engineering record. The chart's six series and endpoint/minimum logic were checked in JavaScript. GitHub renders the Markdown controls, while the interactive chart runs in a local browser.
