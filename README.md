<p align="center">
  <a href="#start-a-world"><img src="docs/gallery/opening26.png" alt="GENESIS · The Living World — a live view over the basin at the end of the opening sequence" width="100%"></a>
</p>

<h1 align="center">GENESIS · The Living World</h1>

<p align="center"><b>Follow one animal. Trace its family. Change the climate and replay the outcome.</b></p>
<p align="center">Windows x64 preview &nbsp;·&nbsp; Godot 4.7.2 &nbsp;·&nbsp; Offline &nbsp;·&nbsp; life-1.1.3</p>
<p align="center"><a href="#start-a-world">Play</a> &nbsp; / &nbsp; <a href="#field-guide">Field guide</a> &nbsp; / &nbsp; <a href="#the-basin-record">Explore data</a> &nbsp; / &nbsp; <a href="#inside-the-engine">Engine</a> &nbsp; / &nbsp; <a href="docs/native-report.md">Engineering report</a></p>

GENESIS is a 3D artificial-life sandbox. A grazer's last meal changes the plant stock in its cell. A hunter can turn that grazer into food for a scavenger. Parents spend energy to reproduce, and offspring inherit traits that you can inspect. A seeded clock lets you revisit those decisions and try a different intervention.

> [!IMPORTANT]
> **Development preview.** Windows testing is underway. Frame-time and release qualification are still open. The simulation is an artificial model. Its outcomes do not predict natural ecosystems.

## Start a world

1. Clone the project with `gh repo clone KRAZATEC/genesis-the-living-world` and open its directory in PowerShell 7.
2. [Provision the pinned editor and templates](#provision-a-fresh-checkout) once. Double-click **Launch GENESIS.cmd**.
3. Choose **New world → Balanced Basin**, enter seed **101**, then **Enter preview**. Select **Track** to find a nearby animal.

<details>
<summary><b>Quick controls</b> · Fly, inspect and step through a decision</summary>

| Explore | Investigate | Time |
|---|---|---|
| <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> fly | <kbd>F2</kbd> cycle maps | <kbd>,</kbd> hold or run |
| <kbd>E</kbd> / <kbd>Q</kbd> rise or descend | <kbd>F5</kbd> track | <kbd>.</kbd> step 0.1 s |
| Right-drag to look | <kbd>F6</kbd> Journal | <kbd>]</kbd> change speed |
| Scroll to zoom | Click land to inspect | <kbd>Space</kbd> pause |

[Controller and keyboard reference](#run-the-preview) · [Save and restore](#checkpoint-and-experiments)

</details>

## Field guide

Select a portrait to inspect its full in-game capture. Open a field exercise below to try it yourself.

| [![Gold grazer with turquoise horns](docs/gallery/species0.png)](docs/gallery/species0.png) | [![Red hunter with dark markings](docs/gallery/species1.png)](docs/gallery/species1.png) | [![Blue scavenger with a ridged shell](docs/gallery/species2.png)](docs/gallery/species2.png) |
|:---:|:---:|:---:|
| **Grazer** · Feed or flee | **Hunter** · Pursue prey | **Scavenger** · Find remains |

<details>
<summary><b>01 &nbsp; Observer</b> · What made it run?</summary>

Track a grazer, open **Journal** and enable **Observer**. Watch the latest decision scores and target ID. Hold time near a pursuit. Step forward and compare energy, health and intent. Bookmark an animal to find it again in this session.

[![Field journal showing recorded population history](docs/gallery/journal.png)](docs/gallery/journal.png)

</details>

<details>
<summary><b>02 &nbsp; Creator</b> · Can you move food without creating any?</summary>

Switch to **Creator**. Hold time and click a productive cell. Mark it as a plant donor in Journal. Select a second cell with free capacity and confirm the move. Step once to see the receipt. The transfer moves exactly 1 BU or fails in full. Animals can also feed during that tick.

[![Distribution of animals in the basin](docs/gallery/distribution.png)](docs/gallery/distribution.png)

</details>

<details>
<summary><b>03 &nbsp; Research</b> · What changed under drought?</summary>

In **Experiments**, choose seeds `101,202,303`, duration `400` and **Drought**. Every replicate starts with 230 grazers, 35 hunters and 35 scavengers. Predict which treatment ends with more survivors, then expand the result.

<details>
<summary>Reveal the paired counts from the reference runs</summary>

| Seed | Balanced | Drought | Difference |
|---:|---:|---:|---:|
| 101 | 323 | 286 | −37 |
| 202 | 328 | 289 | −39 |
| 303 | 326 | 290 | −36 |

The drought runs averaged 37.33 fewer living animals. Compare births and deaths before attributing that difference to starvation. [Inspect the calibration report](docs/remediation-report.md#longer-paired-trials).

</details>
</details>

<details>
<summary><b>04 &nbsp; Environments</b> · Compare the plateau and forest</summary>

| [![Arid plateau](docs/gallery/biome3.png)](docs/gallery/biome3.png) | [![Cold forest](docs/gallery/biome4.png)](docs/gallery/biome4.png) |
|:---:|:---:|
| Arid Plateau | Cold Forest |

Reuse a seed across presets. Compare moisture, vegetation and distribution. Both experimental environments change several conditions at once.

</details>

## The basin record

**100,000 ticks · 6,570 births · 6,656 deaths · 214 survivors**

The seed-101 run began with 300 animals. No intervention or rescue occurred. All three groups survived this run. [Browse the 100 recorded samples](docs/gallery/seed-101.csv) or open the [interactive explorer](docs/gallery/explorer.html) locally after cloning.

```powershell
Start-Process .\docs\gallery\explorer.html
```

Choose a species, move the slider, or jump to the lowest observed population. The viewer works offline. GitHub shows the HTML source and the CSV table directly.

<details>
<summary><b>Check your prediction</b> · Which group reached the smallest sampled population?</summary>

Hunters reached **17** at ticks **91,000** and **97,000**. The first of these samples contained 165 grazers and 24 scavengers. The final sample contained 168 grazers, 21 hunters and 25 scavengers. These are thousand-tick observations. The simulation also checked survival at 100-tick intervals.

</details>

## Inside the engine

```mermaid
flowchart LR
    A[Creator commands] --> B[Simulation port]
    B --> C[Fixed 100 ms tick]
    C --> D[Resources and weather]
    D --> E[Behaviour and inheritance]
    E --> F[Frozen frames]
    F --> G[3D scene and audio]
    F --> H[Journal and charts]
    C --> I[Checkpoints and replay]
```

[Domain rules](game/domain) · [Simulation port](game/ports/simulation_port.gd) · [Tests](game/tests) · [Architecture decisions](docs/decisions) · [Windows QA](docs/qa-windows.md) · [Licenses](THIRD_PARTY_NOTICES.md)

The following sections cover setup, play, recovery and verification in detail. [Return to the start](#start-a-world).

The current development build runs a seeded artificial ecosystem on Windows x64. Read [status](docs/status.md), [blueprint](docs/blueprint.md), [phase gates](docs/prompts.md) and [repository instructions](AGENTS.md).

## New controls and recovery

The field guide advances when you track an animal, open Journal, select the biomass layer, inspect terrain and step the held clock. Skip or restart it from Journal. The same panel can bookmark up to twelve creature observations in the current session. These return to the creature record, without changing simulation time.

In Creator mode, select a cell, open Journal and choose **Mark plant donor**. Select another cell, return to Journal and confirm the 1 BU transfer. The receipt appears after the next tick. The destination needs room for the full amount. Observer mode blocks edits. Settings now covers the field and clock shortcuts as well as camera keys.

In Experiments, **Stop run** retains completed replicates. **Export locally** writes an explicitly partial JSON and CSV pair for canceled work. Use `python tools/analyze.py PATH_TO_COMPLETE_JSON` for paired statistics. The CLI accepts an optional fourth argument of 32 hex characters. It prints the cancellation file location. Creating that file stops the batch at the next five-tick boundary. Use a fresh token for each run.

See [storage and recovery instructions](docs/decisions/0009-preview-recovery.md) for autosave behavior, file locks and old preferences.

## Run the preview

The current build uses [life-1.1.3](docs/decisions/0010-native.md). Older development saves are preserved separately and cannot be loaded into this model. The medium tier renders the world at 75% linear resolution and the interface at full resolution. High uses native resolution. Use F2 to cycle biomass, moisture, animal density and the natural view. Density saturates at four animals per cell.

On this computer, double-click **Launch GENESIS.cmd**. For a new checkout follow the provisioning steps below first. From PowerShell 7 at the repository root you can also run the project directly.

```powershell
& ./.tools/godot/Godot_v4.7.2-stable_win64.exe --path game
```

Choose **New world → Enter preview**. Start with Balanced Basin, seed 101. Fly over the lake, click the shore and compare its cell with a meadow. Cycle **Map layers** to see biomass and soil moisture. The lower panel reports day, local solar time, season, temperature, relative rain intensity, wind speed, sunlight and total plant stock. One biomass unit (BU) represents 1,000 units of the integer stock ledger. The amber diamond is a camera target. Choose Track to follow a creature and open its inspector. Journal shows measured trends, parents, recent events and access controls. Select a suitable cell, open Journal, choose traits and confirm an introduction. New arrivals enter on the next tick.

**Try a paired comparison.** Hold time, select Start drought, then step once to see the applied tick. Resume time to observe the plant total. End drought to restore baseline weather. To compare starting conditions, return to the menu and reuse the same seed with Resource Scarcity (less initial stock) or Climate Shift (drought at startup). Advanced settings accepts 150–300 initial animals. Arid Plateau and Cold Forest are experimental environments. Low shadow quality also shortens the plant drawing distance.

The top right shows the committed tick, simulated seconds and measured speed over the latest complete interval. Hold time to fly around a frozen world, then step by 0.1 s. A due count means the scheduler is catching up. The pause menu suspends the whole preview and preserves your hold selection.

| Action | Keyboard and mouse | Controller |
|---|---|---|
| Fly, rise or descend | WASD, E / Q | Left stick, RB / LB |
| Look | Hold right mouse and drag | Right stick |
| Zoom or move forward/back | Wheel | Use flight controls |
| Orbit / follow / free | O / F / R, click the probe to follow | X / Y / A |
| Pause or resume | Space, Esc or pause button | Start |
| Hold or resume time | Comma | D-pad down |
| Advance one tick while held | Period | D-pad up |
| Cycle 1×, 2×, 5× and 10× | Right bracket | D-pad right |
| Track / open journal | Middle click or F5 / F6 | Pointer required for precise selection |
| Inspect / close cell | Left click terrain / F4 | Mouse required to pick |
| Cycle overlays | F2 or Map layers | Use pointer or keyboard |
| Start / end drought | F3 or drought button | Use pointer or keyboard |
| Navigate, select, back | Tab or arrows, Enter, Esc | D-pad, A, B |

Settings scroll vertically. Choose an action and press a letter, digit or Space to rebind it. Esc cancels capture. Save settings writes [local preferences](docs/decisions/0004-shell.md). Reduced motion bypasses the title fade and holds the probe stationary. The Ambient bus controls a synthesized breeze and tones. Master mute also silences this sound.

## Checkpoint and experiments

Choose Pause → Save locally with no pending command. A verified checkpoint replaces the manual slot and keeps one previous backup. The automatic slot updates every 3,000 ticks and may briefly pause rendering. Archives lists available recovery slots and supports replay from the initial seed when the command history is complete. Enter a recorded tick and use Replay to tick → Open as new branch. Pause → Save branch writes a separate branch slot. Return to the menu and select Continue or Backup. The world opens with time held. Settings remain separate. Saves are development files under Godot's user data directory. Back them up before changing engine or model versions.

Experiments compares each seed against its own baseline, using 230 grazers, 35 hunters and 35 scavengers. Enter comma-separated unique seeds and 10–10,000 ticks in tens. Results count living individuals. Export locally writes a uniquely named JSON manifest and numeric CSV in the application data directory. Keep the JSON for exact long seed strings. Long comparisons may take minutes. This artificial model can go extinct. It has no automatic rescue. Treatment codes are 1 for scarcity, 2 for drought, 3 for the arid plateau and 4 for the cold forest. Changing environments affects terrain and food as well as climate.

Run the extended checks separately from the basin suite. The runner uses the local engine and Python standard library. Inspect the unique output directory it prints. The batch output contains JSON records prefixed by REPLICATE and EXPERIMENT.

```powershell
pwsh -NoProfile -File ./tools/test-life.ps1 -Graphics
& ./.tools/godot/Godot_v4.7.2-stable_win64_console.exe --path game --headless --script res://tests/batch.gd -- '101,202,303' 400 2
```

## Verify the basin

From PowerShell 7 in the repository root, run the complete regression suite or the separate 1080p profile. The graphics suite includes earlier shell and reference tests. Omit -Graphics for headless checks. For profiling keep the window focused and avoid other GPU workloads. The current profile uses seed 101, 300 founders, medium quality, 30 s warm-up and three 120 s camera orbits. It writes frame-time percentiles, tick counts and engine memory estimates to artifacts/basin-*.

```powershell
pwsh -NoProfile -File ./tools/test-basin.ps1 -Graphics
pwsh -NoProfile -File ./tools/test-basin.ps1 -Profile
```

See [terrain, resources and command ordering](docs/decisions/0006-basin.md) and the [basin schema](schemas/basin-v1.schema.json). The clock-1 fixtures below remain independent of the new basin-1 model.

## Verify the reference kernel and clock

Run the first command for the JSON reference results only. The second includes the previous shell regression, reference tests and clock UI checks. Omit -Graphics to run headlessly.

```powershell
& ./.tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path game --script res://tests/reference.gd
pwsh -NoProfile -File ./tools/test-clock.ps1 -Graphics
```

The runner writes artifacts/clock-* and artifacts/shell-* separately. PROTOCOL_EXAMPLES contains sample wire records. REFERENCE_RESULT includes failures and golden trace hashes. See the [protocol and test fixture](docs/decisions/0005-reference-clock.md) and [JSON Schema](schemas/clock-v1.schema.json). No new runtime dependencies.

## Run the Phase 01 tests

```powershell
pwsh -NoProfile -File ./tools/test-shell.ps1
pwsh -NoProfile -File ./tools/test-shell.ps1 -Graphics
```

The second command includes the first suite and opens two short-lived borderless windows. Use an interactive desktop capable of 1920×1080. The runner checks the requested sizes, exits on script failures or missing results and stores logs and captures under artifacts/shell-*. Keep the windows focused during camera checks.

## Phase 00 toolchain probes

From the repository root in PowerShell 7 with Git on PATH, run the following commands. Only the last command needs an interactive graphics session.

```powershell
pwsh -NoProfile -File ./tools/bootstrap/doctor.ps1
pwsh -NoProfile -File ./tools/bootstrap/smoke.ps1
pwsh -NoProfile -File ./tools/bootstrap/smoke.ps1 -Graphics
```

Doctor exits 1 on a missing or mismatched required tool. Smoke copies the blank fixture into a fresh ignored artifacts/probe-* directory and reports its path. It imports, boots the headless editor, tests GDScript, exports and launches both unsigned Windows builds. Graphics also captures blank Forward+ and Compatibility frames. Inspect logs and PNGs there. Allow about 220 MB per run. Each run is independent.

## Native ecology on Windows x64

A fresh checkout uses GDScript. To enable the C++20 path, close Godot and use PowerShell 7 with the pinned engine, Git, Python and Visual Studio 2022 C++ tools installed. The first build fetches the pinned bindings and installs SCons in an isolated environment.

```powershell
pwsh -NoProfile -File ./tools/build-extension.ps1 -Provision
pwsh -NoProfile -File ./tools/test-native.ps1
```

Omit `-Provision` on subsequent builds. Wait for `NATIVE_PARITY_OK` before launching. Move the generated `game/bin` outside the project while Godot is closed and reimport to return to GDScript. Keep the model version fixed. [Read the integration decision](docs/decisions/0010-native.md).

<details>
<summary>Explore the creature workshop</summary>

Follow **Dawncrest**, **Emberstride** and **Tideback** in the [field guide](#field-guide). Inspect the [original Blender authoring script](tools/author_creatures.py), [geometry and animation inventory](content/creatures.json), [runtime pool](game/world/rig_pool.gd) and [material](game/world/hide.gdshader). All three GLBs are included. Blender is only needed for authoring.

</details>

## Optional native loader check

With VS 2022 Build Tools and its x64 C++ workload installed, run `pwsh -NoProfile -File ./tools/bootstrap/abi.ps1`. The process loads Developer PowerShell, generates the pinned editor's C header, builds a minimal C++20 DLL and checks scene initialization during a blank run. It uses neither SCons nor godot-cpp. The extension build above runs the full bridge comparison separately.

## Provision a fresh checkout

Skip this step on the prepared machine. Obtain the two **standard** archives listed in [dependencies.json](tools/bootstrap/dependencies.json) from the [official release](https://github.com/godotengine/godot-builds/releases/tag/4.7.2-stable). Save both in Downloads. Keep the original names. The template archive is about 1.28 GB and the editor ZIP is 86 MB.

```powershell
pwsh -NoProfile -File ./tools/bootstrap/setup.ps1 -Archives "$HOME/Downloads"
pwsh -NoProfile -File ./tools/bootstrap/doctor.ps1
```

Setup verifies SHA-256 before extracting only the editor and matching Windows x64 templates. It refuses an existing installation. To repair or uninstall, close the editor and move just .tools/godot aside, retaining any desired editor settings. No global PATH edits or network access during setup. Re-run setup for a repair. Keep Python, SCons and optional add-ons out of this baseline.

## Underlying CLI

Run these from the repository root in a fresh output folder. The [export preset](tools/bootstrap/blank/export_presets.cfg) belongs to the probe only.

```powershell
$g = (Resolve-Path .tools/godot/Godot_v4.7.2-stable_win64_console.exe).Path
$d = (New-Item -ItemType Directory "artifacts/manual-$([guid]::NewGuid())").FullName
Copy-Item tools/bootstrap/blank $d -Recurse
& $g --headless --path "$d/blank" --import
& $g --headless --path "$d/blank" --editor --quit
& $g --headless --path "$d/blank" --quit-after 60
& $g --headless --path "$d/blank" --export-debug "Windows Desktop" "$d/debug.exe"
& $g --headless --path "$d/blank" --export-release "Windows Desktop" "$d/release.exe"
```

See [Godot export requirements](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html), [portable editor data](https://docs.godotengine.org/en/4.7/classes/class_editorpaths.html) and [notices](THIRD_PARTY_NOTICES.md).
