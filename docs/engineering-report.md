# GENESIS • Engineering review

This is the historical preview report. See the [current remediation report](remediation-report.md) for life-1.1.2, including the 100,000-tick result, packaged Windows checks and outstanding gates.

17 December 2026 · Windows 11 x64 · local development branch without a baseline commit

## Decision

**Development preview. Release gate failed.** A local artificial-life workflow exists. The original production scope exceeds what these tests establish. Do not advertise desktop minimum hardware, unattended long-term persistence, sustainable ecosystems or compatibility with a different engine build. The user authorized continued work across phases. Unmet gates remain explicit. No distribution, signing, tagging, system installation, third-party asset acquisition or changes to global Git ownership settings.

## Review route

1. Launch with [Launch GENESIS.cmd](../Launch%20GENESIS.cmd). Watch or skip the 28-second in-engine opening. New world → Balanced Basin, seed 101. The default count is 200. For measured scenarios choose 230 grazers, 35 hunters and 35 scavengers.
2. Select Track or middle-click near an animal. Check its intent, energy, age and genes. Journal displays sampled trends and navigable recent events. Use Observer to inhibit new interventions. Resume Creator access for the treatment.
3. Select a suitable land cell. Set a founder template in Journal. Hold time and verify that its introduction is queued, then step. Use drought in the same way. Measures refresh at 10-tick intervals.
4. Pause and save after pending commands apply. Return to the menu, Continue or inspect Archives. Replaying from the seed takes time. Use an earlier tick to start a separate branch. A checkpoint opens held.
5. Experiments compares controls with paired drought or scarcity runs. Trial outputs describe only these rules. Inspect the actual distributions before interpreting averages.

## Gate review

| Phase | Status | Evidence and remaining work |
|---|---|---|
| 00–03 | PASS for earlier local scope | Earlier audit, installation, ABI probe, UI, clock and basin evidence retained in [status](status.md). Prior performance readings predate creatures. |
| 04 | Functional PASS, rate FAIL | Stable IDs, bounded queries, typed agents, deterministic claims, finite stocks, death reasons, selection, action ranking and stress fixtures. Perception truncation and ID priority bias crowded interactions. Slope affects suitability. Dense runs remain slow. |
| 05 | Functional PASS for inheritance | Paired births, five loci, parent debit and cooldown, recorded mutations and lineage, sample counts and diversity. Bounded archive and ancestry links. Template sliders have numerical feedback. No dedicated phenotype preview or full tree layout. Extinction is possible. |
| 06 | PARTIAL | Original procedural proxy meshes, instanced distance tiers, gait and eating, interpolation, selection ring, near ground sampling and follow. No reviewed production rigs, clip library, IK certification, death animation or full lighting and morphology gallery. Vegetation can occlude subjects. |
| 07 | PARTIAL | Journal, founder and drought commands, Observer guard, maps and plots. Missing resource editing, comprehensive tutorial, bookmarks, all heatmaps, remappable journal actions, ultrawide and physical controller verification. |
| 08 | PARTIAL | Bounded data-only checkpoint, checksums, backup, reconstruction, branch and continuation. Test scope below. Save uses synchronous validation that may hitch, especially with large archives. One rolling backup per slot. Power-loss, disk-full, concurrent instances, long legacy migration and the timed autosave interval remain uncertified. |
| 09 | FAIL production gate | Skippable live opening, three prototype animals, weather, synthesized ambience, interactive and headless tests. Missing spatial calls, full audio mix and captions, art approval, two-hour human interactive soak and required performance. No demo release. |
| 10 | DEFERRED | Cost exceeds budget. No verified godot-cpp build or native parity proof. No C++ migration or scale claim. Use the reference only. |
| 11 | PARTIAL | Shared headless and interactive experiment engine, bounded input, control/treatment pairs, standard-library analysis. More validation needed for cancellation artifacts, malformed exports, large batches and cold-shift treatment. |
| 12 | DEFERRED | No neural policy, training or tensors. Evaluate only after baseline calibration and repeatable holdout protocol. |
| 13 | PARTIAL | Three 512 m environments with different height, resource and temperature fields. All use the same animal and world code. Larger maps, migration model and production asset signoff remain gated. |
| 14 | FAIL | Regression work, bounds checks, recovery fixtures, performance evidence and a headless soak. Incomplete access, hardware, memory, offline packaging and security matrix. |
| 15 | BLOCKED | Phase 14 failed. No game RC or installer. Phase 00 probes are blank bootstrap fixtures. No clean target smoke or independently verified Linux or macOS build. |
| 16 | BLOCKED | Depends on a reviewed desktop release. No possession or documentary director. Automatic opening camera does not qualify as the documentary mode. |
| 17 | BLOCKED | Desktop prerequisite unmet. No browser/device compatibility certificate, mobile controls, WASM build, SDK or signing validation. No hosting. |

## Controlled trial results

Observed 400 ticks per run at 100 ms per tick. Starting populations 230/35/35. Seed 101 control repeated as a check and excluded from the paired sample. [Raw direct trials](../artifacts/life-de01dc16-1469-469f-bc04-ed57739db78b/domain/output.txt) and [batch output](../artifacts/life-de01dc16-1469-469f-bc04-ed57739db78b/batch/output.txt). Drought changes heat, rain and growth together. No inference about a single isolated physical cause.

| Seed | Control births / deaths / living | Drought births / deaths / living | Difference in living | Control / drought p95 tick ms |
|---|---|---|---:|---|
| 101 | 80 / 67 / 313 | 80 / 72 / 308 | −5 | 46.769 / 33.956 |
| 202 | 79 / 79 / 300 | 82 / 84 / 298 | −2 | 24.870 / 31.800 |
| 303 | 66 / 96 / 270 | 69 / 106 / 263 | −7 | 35.184 / 26.746 |

Mean paired change −4.67 individuals, median −5, sample variance 6.33 individuals squared, n=3. Final highest living depth was two across the six runs. Across the seven direct trials, the largest sample of total candidate visits in a tick was 2,717. Seed 101 repeat hash matched at tick 400. Six independently executed batch results matched direct hashes. Tick p95 exceeded the 8 ms gate in every run. Timings are local editor observations and include machine load.

## 1080p performance gate

Command `pwsh -NoProfile -File ./tools/test-basin.ps1 -Profile`. [Raw output](../artifacts/basin-883f6f24-b2b8-45c3-98b1-87411b198eb5/profile/output.txt). Godot 4.7.2.stable.official.ed1daf0bf, Forward+ Vulkan 1.4.323, Intel Core i5-1235U, Intel UHD, 7.69 GiB RAM. Seed 101, 300 founders, medium quality, 1×, single evolving world. Warm-up 30 seconds then a repeatable camera path for three 120-second samples. This profile preceded the final archive UI, autosave and journal map changes. It excludes checkpoint stalls. Development tools were in use on the host. No packaged or clean-machine inference.

| Pass | Frames | p50 / p95 / p99 ms | Ticks | Peak living / near tier | Peak draws |
|---|---:|---|---:|---|---:|
| 1 | 2,543 | 38.895 / 84.013 / 97.416 | 1,200 | 369 / 13 | 136 |
| 2 | 2,461 | 41.017 / 86.321 / 99.768 | 1,200 | 382 / 16 | 147 |
| 3 | 2,628 | 36.691 / 83.529 / 94.669 | 1,201 | 365 / 2 | 158 |

Peak engine memory estimate 106,667,157 bytes. Peak renderer video memory estimate 244,724,160 bytes. Near tier is a distance classification and includes off-camera animals. Visible count, GPU timing breakdown and driver allocation totals remain unmeasured. The harness exited 0. Both the 60 fps median and 25 ms p95 frame targets failed. Find costs in spatial queries, snapshot construction, instance uploads and shaded terrain using instrumented comparisons before choosing a native port. No tick dropping.

## Stability and recovery

[100,000-tick log](../artifacts/soak-645d69b4-6d0c-484f-b208-ca03920ead11.log) from the balanced model before the additional presets. Every hundred ticks the harness checked accounting, finite positions and vital ranges. It sampled population 103 at 6,000, 909 at 9,000, 859 at 10,000, one at 14,000 and zero at 15,000. Final births 2,443, deaths 2,743. Total elapsed 544.12 seconds. Static memory at tick 10,000 was 35,606,013 bytes. At ticks 15,000 and 100,000 it was 31,033,177 bytes. The empty tail does not certify sustained memory or workload performance with live creatures. No rescue was applied. Final digest 68dd4ab081b304924e7947e4d6f01a7e47f0c77e37907cb08ee4118d4befabbe.

[Checkpoint fixture](../artifacts/life-de01dc16-1469-469f-bc04-ed57739db78b/checkpoint/output.txt) paused at 257 with a drought at tick 12. The file measured 226,761 bytes. Write including validation took 313.275 ms, reload took 332.513 ms. Rebuilt from commands and independently restored from checkpoint. Compared continued states 100 ticks later. Diversity accepts absolute round-trip error below 1e-14. Integer counters and state hashes require equality. Tests reject invalid positions, ancestry cycles, oversized stock, wrong checksums and versions. UI exercised truncation and backup loading. A checksum detects accidental corruption. It provides no authenticity guarantee.

Separate engine processes executed `res://tests/restart.gd` with the same fresh QA slot identifier. The [writer](../artifacts/restart-1e9128d502f946bb8edbf35285982df4-write.log) saved tick 30. The [reader](../artifacts/restart-1e9128d502f946bb8edbf35285982df4-read.log) verified the digest and advanced to tick 60 with the same hash as an uninterrupted reference. This tests the development executable on one machine. The optional UI replay reconstructs a chosen position from the start. Only the recorded endpoint carries an expected hash.

## Changed components

| Area | Source files |
|---|---|
| Model | game/domain/life.gd, kernel.gd, contract.gd, environment.gd and land.gd |
| Application | game/boot.gd, config.gd, ui/wizard.gd, field_panel.gd, journal.gd, replay.gd and lab.gd |
| Presentation | game/world/basin.gd, fauna.gd, opening.gd, soundscape.gd, terrain.gd, foliage.gdshader and soil.gdshader |
| State and experiments | game/ports/simulation_port.gd, checkpoint.gd, archive.gd and experiment.gd |
| Verification | game/tests/shell.gd, basin_ui.gd, life.gd, life_ui.gd, checkpoint.gd, restart.gd, batch.gd, biomes.gd and soak.gd. tools/test-life.ps1, analyze.py and verify-content.py |
| Records | README.md, THIRD_PARTY_NOTICES.md, docs/status.md, this report, ADR 0007, schemas/life-v1.schema.json and content/manifest.json |

## Final regression evidence

Windows PowerShell 7.7 launched the pinned console editor, first via `pwsh -NoProfile -File ./tools/test-basin.ps1 -Graphics`, then via `pwsh -NoProfile -File ./tools/test-life.ps1 -Graphics`. Counts below include repeated assertions across surfaces. See local artifacts for the captures, logs and metrics.

| Suite | Headless | 1280 × 720 | 1920 × 1080 |
|---|---:|---:|---:|
| [Shell and experiments](../artifacts/shell-36ea1d18-ebdf-4cc6-b9c2-6256656dc12a/) | 93 | 112 | 112 |
| [Clock](../artifacts/clock-8535d291-70c8-4bdb-bd8f-9e8bebcb6d47/) | 255 reference + 26 UI | 33 | 33 |
| [Basin](../artifacts/basin-2cad97ed-bd1d-4e4c-a4f8-b7aed485134c/) | 124 domain + 90 UI | 99 | 99 |
| [Living world](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/) | 54 biome + 38 checkpoint + 47 domain + 74 UI | 101 | 101 |

Both commands exited 0. Across these suites 1,491 assertions passed with zero failures. [Final paired batch](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/batch/output.txt) also passed the independent hash comparison with identical paired differences. The output directories store raw evidence and are excluded from source control.

The final [life fixtures](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/domain/output.txt) repeated the population results with p95 ticks from 21.867 to 29.823 ms. Run-to-run variation did not resolve the budget miss. The [branch and checkpoint fixture](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/checkpoint/output.txt) passed 38 checks. Programmatic opening captures sampled specific time offsets and do not validate continuous cinematic pacing. Sample frames reviewed include the [journal map](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/1280x720/distribution.png), [hunter](../artifacts/life-eb4cee38-a480-4c74-a823-30f81b6c944a/1280x720/species1.png) and [paired export](../artifacts/shell-36ea1d18-ebdf-4cc6-b9c2-6256656dc12a/1280x720/experiment.png). On sloped ground the selection ring can intersect the surface. The utility heading can be empty before the first decision. The map relies on color for the combined species view. No subjective listening assessment was performed.

## Defects found during development

- Corrected early return on a successful creation code, unparented scene objects during cancellation and leaked WAV playback in the dummy audio backend. Headless audio is disabled.
- Debited offspring energy and structural reserve consistently. Earlier measurements with an unfunded reserve were excluded.
- Adjusted follow framing after a blocked view. Switched chart assertions to actual committed ticks. Fixed reuse of frozen command records when canceling then retrying a restore.
- A standalone batch attempt produced values despite a dependency parse error. It was excluded. The combined runner rejects script errors, warnings, missing summaries and nonzero exit codes.
- The final integration pass found a chart coordinate typing error, an obsolete three-preset wrap check and a branch copy incompatible with the checkpoint reader. Corrected the coordinate type, exercised all five choices and used the on-disk numeric representation for forks. QA exports and test checkpoints use unique names in the local Godot application data folder.
- [ADR 0007](decisions/0007-life.md) explains model choices. [Schema](../schemas/life-v1.schema.json), [content manifest](../content/manifest.json), [notices](../THIRD_PARTY_NOTICES.md) and [run instructions](../README.md) accompany the code. Evidence paths are local and ignored by Git.
