# GENESIS: THE LIVING WORLD
## Production blueprint • v1.0 planning baseline • 17 December 2026

**Tagline:** Don't build a world. Give it the ability to evolve.

**Product identity:** A local-first artificial-life engine and cinematic 3D simulation laboratory. It combines evolutionary computation, procedural morphology, autonomous agents, ecological modelling, interactive scientific visualisation and an original speculative alien environment.

**Status:** Design and engineering specification, not an implemented game or validated scientific model. All numbers below are proposed budgets or defaults, subject to measurements and calibration. No project repository, assets or hardware have been inspected. Changes to these assumptions must be recorded in ADRs (architecture decision records).

## 1. Vision and product requirements

The player creates a seeded environment, introduces functional artificial organisms, changes ecological pressures, observes population outcomes and investigates the recorded causes of events. Individual lives and outcomes matter: a creature can starve, reproduce, compete, leave descendants, migrate or die. Evolution is variation + inheritance + differential reproductive success, not a scripted march toward higher intelligence. Learning during a lifetime is separate from genetic inheritance unless an explicitly labelled experiment changes that rule.

### Design pillars

1. **Life emerges from systems:** creatures obey transparent, bounded, testable rules rather than authored population outcomes.
2. **See the invisible:** every phenotype, decision, event, lineage and metric is discoverable through the visual interface.
3. **Beauty serves understanding:** cinematic lighting, anatomy, locomotion, weather and transitions; clear overlays; data remains legible.
4. **Reproducible experiments:** explicit seeds, parameters, model version, commands, initial state, and replay guarantees.
5. **Accessible local simulation:** no compulsory login, server, GPU inference API or network connection in the core experience.
6. **Scalable architecture:** visual detail and simulated population are separate dimensions; downgrade graphics before changing published model semantics.

### Intended audience and loops

| Audience | Value | Main loop |
|---|---|---|
| Curious observer | Immersive living world | Launch scenario → follow organism → time accelerate → discover event → inspect lineage |
| Creator | Manipulable ecology | Configure world → seed life → intervene → observe consequences → save scenario |
| Student/research learner | Explainable experiments | Choose hypothesis → run control and treatment with multiple seeds → compare metrics → export |
| Survival player (expansion) | Experience creature's niche | Select organism → perceive world → move/feed/avoid danger → return to observation |
| Visual artist (expansion) | Original cinematic nature footage | Choose subjects → camera path → capture footage → share replay metadata |

### Scope tiers and release

**Vertical slice (VS):** one 512 × 512 m fictional basin; land and shallow water visual layer; three constrained quadrupedal archetypes (grazer, hunter, scavenger); 150–300 configurable artificial organisms, resource regeneration, metabolism, perception, utility decisions, reproduction, bounded mutations, mortality, inheritance and lineage; day/night; free/follow/orbit cameras; three scenario presets, basic environment controls, organism inspector, chart and native save/load. No multiplayer, procedural planets, humanoids, flight, neural learning or full ecosystem chemistry. A fun, understandable 10-minute demo.

**Desktop v1.0:** 3 biomes (temperate basin, arid plateau, cold forest) within finite maps up to 1–2 km square, supported rigs, migration corridors, seasonal/resource/weather pressures, ecology calibration, Creator/Observer/Research modes, optional constrained evolved policy, comparison runs, history/replay, polished intro/tutorial, accessibility, export. Windows x64 and Linux x64 certified first; macOS added if actual signed/tested build available.

**Later expansions:** Survival and Documentary modes, swimming/flying morphologies, AI training laboratory, replay cinematics, larger streamed regions, mobile/web compatibility edition, additional biomes, crowds, experimental cooperative intelligence. Primitive social structures are a research question, not a promised outcome. Full astronomical planet surfaces, multiplayer, realistic evolutionary biology, open-ended anatomical topology and biological wet-lab applications are out of scope for v1.

## 2. Experience, direction and interface

### Opening sequence / first launch

Original 25–35 second in-engine sequence, skippable immediately and permanently disabled in reduced-motion mode. Fade from darkness into macro shot of seed-like organism silhouette, camera rises past dew and foliage to basin panorama at sunrise, speed-ramp day-night cycle, follow a small herd, display GENESIS title, then settle into live main-menu background. Do not present a prerecorded cinematic as real simulation. Audio begins quietly; settings accessible before playback. No branded imitations or third-party assets without rights.

Main menu: Continue (only if valid save), New World, Experiments, Settings, Credits, Exit (desktop). Continue offers recovery if save corrupt. New World wizard: choose preset (Balanced Basin / Resource Scarcity / Climate Shift), seed (randomize/copy/enter), map, initial species counts, climate baseline, resource budget, mutation probability, simulation speed and quality preset. Validation shows caps and expected performance. Advanced fields collapsed. Preview uses terrain thumbnail; seed + same generator version reproduces map. Start triggers loading with real progress/cancel, then a tutorial that can be skipped/resumed. Tutorial: movement, selection, pause/step, inspect food/energy, follow, change rainfall, compare population chart, save. Return to menu confirms unsaved changes; autosave on safe tick boundary.

### Main viewport layout

- Center: immersive 3D view, selected subject outline (never occludes silhouette), contextual icons only when selected/overlay enabled.
- Top bar: world name/seed copy, simulated day/generation summary, speed (pause, 1x/2x/5x/10x), single tick, menu, mode selector, settings.
- Left collapsible panels: species list + search; world controls; experiments; tool palette (select, spawn, inspect, paint resources where permitted). Creator interventions are logged before applied.
- Right contextual inspector: organism ID, archetype, age, energy, health, velocity, senses, current action + top three utility scores, genotype/phenotype, parents/offspring, cause of death; inspect cell/plant/species when selected instead. Missing data labelled unknown, not zero.
- Bottom collapsible timeline: events, bookmarks, population curves, scrub recorded history (read-only playback; fork opens new branch explicitly).
- Minimap/topographic overlay: camera marker, habitats, selected animal, biome legend, resource/temperature/density/migration heatmaps. Overlay units, time and scale visible; categorical palette separate from gradients.
- Toasts: births/deaths aggregated, significant events, saves, failures; rate limit. No decorative pseudo-live numbers.

### Interaction

WASD + mouse look, wheel speed/zoom, RMB orbit; Q/E vertical; click select; Esc closes panel then pause/menu; Space pause; F follow; configurable keys, drag-pan, controller navigation and safe cursor capture. Input contexts prevent typing shortcuts; sensitivity/invert Y, FOV, camera collision/ground clamp, recenter and lost-target handling. Camera modes free, orbital, follow with damped offsets, overhead map; cinematic mode later. Controller deadzones, focus order, tooltips with actual shortcut. Touch controls only in compatibility edition. No input method is mandatory for pause/save/menu.

### Modes and permissions

Observer: read/select/pause/speed/overlay; Creator: same plus explicit interventions; Research: scenario runner, immutable input manifest, no unlogged mutation of active treatment; optional supervised debug changes fork run. Survival later: possession only sends Move/Feed/etc commands through same rules, logs intervention, cannot exploit physics or override death; possess eligible organism, exit seamlessly, death returns to Observer. Documentary later: subject tracker, event criteria, camera collision checks, narration from event IDs with deterministic templates; optional local model only with disclosure and factual guardrail. Offline captions/transcript. Modes share world state; preserve selection/time and visibility per mode.

### Visual art and sound bible

Original alien naturalism: ochre volcanic rock, cool slate shadows, sage vegetation, teal shallow water, warm amber reproductive displays; bioluminescence rare and functional. Three creatures have distinct silhouettes, gait, material and body scales. Grazer low rounded head, broad feet; hunter lean runner with narrow shoulders; scavenger squat angular shoulders and strong nose. Never imitate recognizable franchise creatures. Concept art before model; reference mood, not copy. Camera uses physically plausible scale, focal length, atmospheric perspective; restrained bloom, no constant chromatic aberration. Interface: dark translucent graphite panels, high-contrast typography, teal active state, amber warnings, consistent spacing; no text on noisy backgrounds without scrim. Focus outlines, icons with labels, text resize 100–150%, non-color indicators, reduced motion, subtitles, master/music/ambient/SFX sliders, mute when unfocused option. Audio: crossfading wind/forest/water, spatial animal footsteps/calls, sparse original opening music, duck ambient on alerts, voice limiting, missing audio fails silently with logs; no unlicensed music.

## 3. Technology and dependency policy

Use a pinned supported stable Godot 4 release, matching export templates and godot-cpp tag verified against its compatibility docs. Do not hardcode an unverified latest version. Forward+ desktop renderer as quality tier, Compatibility fallback only with tested features. GDScript for scene/UI/adapter and first functional reference kernel. Native C++20 standalone kernel + GDExtension adapter introduced after parity and benchmark; do not bind domain rules to Node or graphics types. SCons for extension via godot-cpp and CMake/CTest for pure native core (one shared source list to avoid divergence). Python 3.12+ provisioned in isolated tooling environment for calibration and optional training, not required to play. JSON configs/manifest, bounded binary snapshots, optional tabular CSV exports; SQLite optional only if later querying justifies it. No mandatory DB/server/LLM.

| Dependency | Decision |
|---|---|
| Godot + godot-cpp | Required engine; extension optional in VS; pin compatible exact versions |
| Jolt | Prefer engine's supported backend if verified for pinned release; decorative near-field physics only; do not link second competing physics engine |
| Terrain3D | Optional desktop visual terrain adapter after compatibility spike; use generated chunk mesh fallback; simulation samples same canonical height grid |
| FastNoiseLite | Engine-provided noise first; use deterministic custom sampling/hash for authoritative model unless verified parity |
| Blender + Material Maker | Authoring tools, export glTF/GLB + PBR textures; only approved source assets shipped |
| Recast | Engine navigation first; local steering/grid for mass agents; no extra Recast library initially |
| Effekseer | Optional cosmetic VFX after native GPU particles benchmark; not core dependency |
| PyTorch | Optional offline training, locked environment; no runtime dependency unless justified |
| meshoptimizer | Optional asset processing after profiling import/export; not required |
| Wicked Engine, Voxel Tools, ozz-animation | Defer; separate engine/voxel/animation system not justified in v1 |

Before installing any dependency, inspect README/license/release compatibility/API, record immutable tag/hash/source, size, transitive deps, platforms, install and uninstall instructions, license notice, smoke test and fallback. Never force all repos into one project. Use Git LFS for large owned binary sources where configured, no .godot cache/build artifacts or secrets in Git. No unapproved external purchases or credentials.

Platform assumptions: Terrain3D documents experimental/unsupported platform/renderer combinations; verify chosen version rather than assuming it works on mobile/web. Native extensions must be built per architecture with matching engine ABI. Godot worker threads must not mutate scene nodes or perform unsafe GPU operations. Web/mobile have separately scoped quality and population budgets and may use the reference kernel only; test actual export separately.

Primary references (checked for planning 2026-12-17; re-check pinned release):
- https://docs.godotengine.org/en/stable/engine_details/engine_api/gdextension/what_is_gdextension.html
- https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html
- https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html
- https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
- https://github.com/TokisanGames/Terrain3D/blob/main/doc/docs/platforms.md
- https://github.com/TokisanGames/Terrain3D/blob/main/doc/docs/installation.md

## 4. System architecture and repository layout

Strict dependency direction: UI/scene → SimulationPort → reference or native adapter → pure kernel → domain data. Data read as immutable snapshots; user inputs become commands, never mutate kernel memory. Renderer and sound consume snapshots/events, not the other way around. Runtime clock per world, one writer, multiple read-only consumers. Research batch runner uses the same simulation model, not a loosely similar Python rewrite. Python generates scenarios/analyses exported logs; native CLI is the batch executor when ready.

```mermaid
flowchart TD
 A[Godot UI and cameras] --> B[SimulationPort / command queue]
 B --> C[Authoritative fixed tick kernel]
 C --> D[World grids and spatial index]
 C --> E[Agent decisions and movement]
 C --> F[Ecology reproduction genetic model]
 C --> G[Events metrics snapshots]
 G --> H[Godot renderer audio and overlays]
 G --> I[Save replay and experiment export]
 J[Headless experiment CLI] --> C
 K[Offline Python analysis/training] --> I
 R[Validated model weights] --> E
```

```text
GENESIS/
  AGENTS.md                  # Codex rules, use accompanying file
  README.md                   # quickstart, system requirements, controls
  LICENSE                     # owner chooses license before public release
  THIRD_PARTY_NOTICES.md
  .gitignore .gitattributes .editorconfig
  .github/workflows/          # import, tests, native, packaging
  docs/
    blueprint.md              # this document
    prompts.md
    decisions/                # ADRs and alternatives
    architecture/             # contracts, diagrams, units, tick ordering
    design/                   # UX, art, audio, accessibility, tutorial
    science/                  # model assumptions, calibration, limitations
    platform/                 # compatibility matrix and release checklist
    qa/                       # test plan, benchmark reports, test artifacts refs
    status.md                 # last gate, work remaining, commands and results
  game/                       # Godot project root
    project.godot
    export_presets.cfg        # no credentials
    addons/                   # pinned optional plugins
    autoload/                 # App, Settings, SceneRouter, WorldSession, Audio
    scenes/
      boot/ intro/ menu/ world/ tutorial/
      creatures/ vegetation/ environment/
      ui/ inspector/ research/ overlays/ replay/
    scripts/
      domain/                 # pure state, rules, deterministic reference kernel
      ports/                  # SimulationPort and adapters
      world/                  # terrain visual adapter, chunks, resource views
      creatures/              # visual rigs, animation, mesh pool
      systems/                # snapshot presenter, LOD, camera, effects
      ui/ input/ persistence/ telemetry/ debug/
    resources/
      scenarios/ species/ genomes/ biome/ quality/ ui_themes/
    assets/
      models/ textures/ materials/ shaders/ audio/ fonts/ icons/
    tests/                    # headless reference and scene tests
  native/
    CMakeLists.txt SConstruct
    core/include/genesis/      # portable public API, plain structs
    core/src/                  # grids, agents, rng, genetics, ecology, events
    gdextension/               # registration and boundary marshaling
    cli/                       # batch runner/benchmark
    tests/ fixtures/
    vendor/                   # pinned manifests or submodule; no untracked binaries
  schemas/                    # JSON Schema: scenario, genome, command, manifest, metrics
  content/
    source/                   # .blend, textures, audio project sources/LFS
    manifest.json             # asset IDs, origin, author, license, hashes, budgets
  tools/
    bootstrap/                # doctor and dependency lockdown
    assets/                   # Blender export + validation
    experiments/              # Python analysis, calibration, train/evaluate
    ci/                       # automation scripts
  experiments/
    scenarios/                # control / treatment fixtures
    baselines/                # small golden traces and calibration reports
  tests/
    integration/ fixtures/ golden/ performance/ manual/
  builds/                     # ignored
  artifacts/                  # ignored, CI outputs
```

Start small: no empty directory scaffolding merely to match this tree. Introduce modules when used. Document public boundaries in docs/architecture and keep feature code cohesive, no massive autoload singleton.

## 5. Simulation contract and model

### Time, units and determinism

Coordinates x/z metres, y elevation metres; SI-ish physical display units, temperature °C, normalized abstract energy/water/health in explicitly named simulation units. Fixed dt = 0.1 simulated seconds (10 Hz target); one simulated day initially 600 simulation seconds, configurable and persisted. A generation is individual lineage depth (offspring max parent depth + 1), not equal to calendar days. Global progress can report median lineage depth. Integer tick is authoritative; display interpolates positions between two snapshots. Speed changes ticks scheduled per real second, not dt; speed scheduler accumulator capped to prevent runaway work; if machine cannot keep up, speed achieved displayed and slowdown recorded, never drop model ticks. Pause halts state updates; camera remains usable; step exactly one tick. All command ordering stable (target_tick, sequence). Use deterministic per-world/system/entity RNG from documented integer algorithm and test vectors, not global engine random; explicit seed derivation, stable sorted iteration and tie breaks. Quantise critical values or use integer arithmetic where practical; strict deterministic guarantee only same kernel version/build/platform/floating semantics with matching config/weights, unless cross-platform parity tested. Jolt/visual physics cannot influence canonical outcomes. Threading must reduce by stable ordering; compare single and multi-thread trace before claiming determinism.

### Core types / schema

Use generated/validated schema versioning and units; encode 64-bit IDs/seeds as decimal strings in JSON, integer internally; IDs never reused within a run. Stable species/archetype IDs are authored categories; actual evolutionary clustering optional and labelled heuristic, never assert speciation from distance alone.

| Type | Required fields |
|---|---|
| WorldConfig | schema_version, generator_version, model_version, world_seed, map_size_m, grid_m, dt_s, day_seconds, biome_id, climate ranges, initial organism counts and genome templates, population cap, resource rates, ruleset, quality-independent parameters |
| Agent | id, archetype_id, genome_id, parent_ids, born_tick, generation, sex/reproduction role if enabled, pos/heading/speed, age, energy, hydration optional, health, life_stage, intent, cooldowns, memory summary, alive |
| Genome | id, schema_version, morphology template, bounded trait vector, inherited policy genes optional, parent genomes, mutation log |
| Cell | height_m, slope, habitat, fertility, water access, food biomass, carcass biomass, temp, moisture, occupancy; grid index |
| Command | run_id, sequence, target_tick, type, typed payload, source, validation outcome |
| Event | event_id, tick, type, actor/target IDs, cell, reason code, before/after compact fields, applied command sequence |
| Metrics | tick, counts by archetype, births/deaths causes, energy/biomass, diversity metric and sample count, median lineage depth, resource utilization, dropped telemetry count |
| Snapshot | schema/model/build versions, tick, RNG streams, state arrays, genomes, grids, scheduler state, command cursor, config hash, integrity hash |

Public API conceptual (adapters must provide common behavior):
create_world(config) -> result/run_id; enqueue(command) -> validated receipt; advance_ticks(n) -> tick; read_frame(since_id) -> immutable compact snapshot; read_events(cursor, limit) -> page + next_cursor; query_entity(id); query_cell(x,z); read_metrics(range); save_checkpoint(path); restore_checkpoint(path); export_run_manifest(); reset/dispose(). No unbounded synchronous copies; snapshot rate initial 10 Hz, inspector detail on request; metrics each simulated second, events batched. Errors structured (code, message, context), cancellation cooperative for world creation, batch and loading. Reject NaN/infinite, invalid enums or positions, out-of-range inputs, duplicate sequences; never silently coerce a scientific parameter.

### Tick algorithm (authoritative order)

1. Apply validated commands due at tick start; log changes.
2. Update time/weather and resource fields on scheduled integer frequencies. Rebuild/update cell index deterministically.
3. Sense from start-of-tick snapshot: bounded radius, cell neighbours, max candidate count, awareness and obstacle rules. Stable ties by distance then ID. Cache target for brief time, validate alive/available.
4. Compute utility scores or optional evolved small policy. Assign intent and target; no direct mutation of other agents.
5. Resolve steering/movement via speed cap, slope/water constraints, local avoidance and world bounds; clamp finite positions and resolve deterministic conflicts.
6. Gather feeding/attack claims; resolve in stable order (or documented fair seeded arbitration) without overdrawing resources; update energy/health.
7. Apply basal/metabolic/activity/environmental costs, age, cooldown, health; schedule deaths and births under exact rules.
8. Finalize mortality, carcass budget and reproduction, update lineages/incorporate offspring at end of tick (cannot act same tick).
9. Emit events and sampled metrics, snapshot and state hash at configured checkpoints. Publish read-only render state.

Snapshot state and commands define replay. Use versioned hashes that exclude purely visual/UI settings; canonical byte order and sorted sections. If replay incompatible, offer read-only recorded timeline if available, not pretend new simulation matches.

### Model baseline (tuning, not biological constants)

Grid 4 m nominal: 128×128 at 512 m; terrain canonical height samples independent of visuals. Plant capacity C per cell determined by habitat and fertility. Update every 10 ticks using bounded growth: B' = clamp(B + r × B × (1 − B/C) × dt × climate_factor + seed_regrowth − consumption, 0, C); handle C=0 and empty seed stock. Carcass biomass from dead agent bounded by body reserve, decomposes via bounded rate; scavenging never duplicates food. Water access based on habitat and reachability; hydration off initially if not calibrated. External sunlight resource renewal explicitly accounted; energy bookkeeping tests check no negative stocks or unexplained double allocation, not literal physics conservation.

Energy starts 60 of 100 normalized units, base cost e.g. 0.03 per tick scaled by body mass proxy and metabolism; movement cost distance × coefficient; feeding gain intake × assimilation <= consumed biomass conversion; excess capped and recorded; temperature stress increases cost/health loss; energy zero triggers starvation health decay. Age in simulated seconds, life stage growth curve; age cap and stress mortality. Tunable config, not hard-coded. Population cap 1,000 VS soft experiment guard; cap rejects new births and logs suppression, not silently kills individuals. Live/dead counters exact, no spawning without command or birth event.

Grazer eats plant biomass, hunter seeks prey via bounded perception and cooldown, scavenger targets carcass/limited vegetation if authored. Utility action e.g. eat_score=(1-energy/max_energy)×availability; flee_score=threat_proximity×sensitivity; reproduce_score=energy fraction×maturity×mate_availability; explore_score=novelty×curiosity; rest_score=fatigue. Clamp features [0,1], document weights, hysteresis and switching cost, urgent flee override documented; inspector displays contribution breakdown for utility runtime (not claim causal weights for opaque neural policy). Wander from seeded RNG, seek gradient when no visible target. Local grid routing, obstacle cost, bounded A* budget if necessary; full navmesh only near-field presentation or manual player if it cannot violate domain movement.

### Genetics and morphology

Genome traits typed with min/max/default/mutation scale/heritability and physical mapping: mass proxy [0.5,2], leg length [0.7,1.3], max speed [0.5,2], perception [0.5,2], metabolic factor [0.6,1.6], thermal preference [−10,45] °C, thermal tolerance [3,20] °C, aggression/caution/curiosity [0,1], coloration [0,1], reproductive threshold [0.5,0.95] normalized, maturity age and lifespan bounded. Phenotype maps to speed with body/energy tradeoffs, resource costs and collision scale, not unconstrained traits. Archetype topology immutable in VS/v1; scale only rig-safe bones/meshes; enforce non-intersecting geometry and safe ranges. Default two-parent reproduction within same archetype: mature, sufficiently nourished, compatible, within radius, both cooldown satisfied; stable pairing prevents double mating. Offspring energy deducted from parent reserves + loss; parents can refuse if cost invalid. Each locus chooses parent via seeded crossover then mutation probability and bounded Gaussian/step; clamp or reflect specified, record mutation before/after; no intentional beneficial mutation by default. Asexual alternative only explicitly configured. Parents/child IDs; full ancestry DAG on demand with limits. Genetic diversity report named metric (mean per-locus normalized variance over live genomes) plus sample size; avoid claims of actual species identification. No guarantee of complexity increasing.

### Optional AI research

Ship transparent utility baseline first. Then bounded evolved policy: 12–20 normalized inputs, 8–16 hidden units, 6 discrete action scores, fixed topology/tanh or documented bounded approximation, finite weights and deterministic tie breaks. Inherited weights only if ruleset explicitly chooses neuroevolution; within-lifetime learning separate off by default. Compare policy vs baseline across same seeds, equal resources and population caps; report survival, offspring, energy/stability, runtime and confidence intervals/descriptive variation, not cherry-picked success. Offline training may use Python/PyTorch on recorded state-action-reward or batched native CLI; export validated versioned weight tensors with feature order, shape/range/hash/license; reject malformed checkpoints and fall back only with logged explicit user consent or safe default for new sessions. Avoid reward hacking (resource duplication, hiding at boundaries, absorbing immortality); no online code execution and no LLM per creature. Future RL needs training/evaluation split and reproducible environments; no claim of sentience, consciousness or real biological prediction.

### Ecology and experiments

World weather state: seeded transitions, bounded temperature/rain/wind/moisture; season and day-night feed physiological model only at declared intervals. Drought/cold/wet effects via calibrated factors. Fire/flood/disaster after VS only if deterministic spread, resource effects, navigability and event reason tested; cinematic particles separate. Migration: resource gradients and thermal suitability influence home range; avoid all-at-once map teleportation. Extinction possible; no automatic rescue except explicit intervention. Stochastic fluctuations and scenario stress are expected; track sample distribution instead of exact population shape. Preset baseline seeds (e.g. 101, 202, 303, 404, 505) with predeclared expected invariants and bands calibrated from actual runs. Compare control vs changed climate using paired seeds; save scenario, model hash, duration, treatment change, exclusions and raw metrics. Batch CLI exports CSV, JSON manifest, optional event JSONL; report means/median, sample size, variability, censoring/caps, no fabricated significance. Science note: simplified synthetic model, valid only within stated rules and units.

## 6. Visual engineering and content pipeline

Canonical terrain data feeds renderer and collision/sampling adapter; deterministic normals/height edges shared across chunk boundaries. Chunk size 64 m initially; seeded noise layering, water plane/shore shader, material splat by slope/height/moisture; no holes or seam cracks. Keep rendering terrain data aligned with simulation navigation height; test slope/shore and bounds. Optional Terrain3D after spike, fallback mesh generation. Vegetation drawn per chunk using MultiMesh or pooled instances; visible bounds per chunk (individual instances not automatically culled); model state biomass sampled for density, cosmetic plants don't create edible resources independently. Separate compute of simulation and visible camera; stream presentation only in v1, domain region remains loaded. Use no separate world process unless needed.

Creatures: Blender source in metres, root at floor, axis/orientation documented and verified on export; GLB with named skeleton, skins, material slots and animation clips idle/walk/trot/run/eat/rest/alert/turn/hit/death; optional blend states. Use locomotion speed parameter from actual kernel velocity, smooth heading, gait phase, foot raycasts onto visual terrain and IK within safe ranges; disable expensive IK at distance. Morphology via constrained bone proportion/bounded blend shapes, materials via palette parameters; shared mesh/rig per archetype; no per-agent material/shader recompilation. Near 0–40m full rig and shadow; mid 40–100m simplified rig or reduced animation rate; far 100–250m instanced impostor/mesh; beyond cull with hysteresis, adjust from camera scale and benchmarks. Keep canonical agent ID and selectable marker across LOD transitions. Spawn/despawn pooled nodes, fading optional; no popping through floors, no ragdoll affecting kernel death outcomes. Shadow/collision proxies simplified.

Lighting: sun/sky procedural, physically plausible cycle with adjustable exposure; one major directional light/shadows, local fill selectively, fog distance and height, water Fresnel/ripple, vegetation wind, day/night audio. High: volumetric effects if supported, SSAO/SSIL selectively, anti-aliasing, limited reflections; medium: cheaper fog/shadows/particles; low: baked/simple sky, reduced vegetation/shadow distance, no heavy screen-space features. Settings expose preset and individual values with restore defaults. Reduced motion disables shake, rapid transitions and gratuitous effects. GPU/CPU frame timing overlay hidden by default.

Asset manifest fields: id, filename, type, creator/source URL, license/SPDX or specific permission, modification, attribution, source hash, export hash, units, triangles, texture dimensions, LODs, animations, target platform, review status. Prototype assets clearly marked and replacement gate. Per archetype proposed LOD0 <=20k triangles, LOD1 <=8k, far <=500; shared 1–2k textures (hero 2–4k only after budget), vegetation mostly <=1k triangles, compressed imported textures, audio Ogg/PCM as supported. Asset audit validates missing paths, duplicate IDs, license unknown, huge textures and naming; fail shipping if unresolved. Original UI icons/fonts/audio with attribution. Animation checks: loop seams, root-motion policy (visual only), foot sliding, scale, collision body, blending and death transition. If no asset generation capability, create clearly labelled primitive rig prototypes and file an art task; do not claim production art done.

## 7. Persistence, security, performance and support

Local user:// saves, profiles/settings separate from worlds. Autosave every configurable simulated interval/real minutes at tick boundary; rotate 3 slots, write temp then flush/validate and atomic rename where supported; backup previous valid revision. Save manifest with schema versions, sizes/checksums, config/model hash, seed, last tick, timestamps and thumbnail (optional). Graceful migration only known schemas, backup before upgrading, unknown version read-only/report; no arbitrary code deserialization. Reject path traversal, oversize/invalid compressed payload, excessive counts, NaN, references to nonexistent parents (allow known historical archive). Bound archives/event logs with retention policy and report truncation (never truncate lineage required for current inspector without archive pointer). Replay: command log plus checkpoints and optionally recorded snapshots; arbitrary seek starts nearest checkpoint and reapplies commands with validation. Branch gets new run ID and source checkpoint reference. Corruption recovery UI. Save during pause/load/quit tested. Export CSV quote spreadsheet formula-like cells; sanitize names, local folder permissions, no overwrite without explicit user choice. Do not upload telemetry unless explicit opt-in later; default crash/support diagnostic redacted and local, no secrets, no home paths, no user genome names if exporting support logs. No execute downloaded models/scripts; no mod code in v1.

### Proposed performance budgets (targets, not measured)

Baseline hardware to certify: 6-core desktop CPU, 16 GB RAM, discrete GPU equivalent to GTX 1660-class 6 GB, 1080p; document exact machine/OS/driver and renderer. Reference VS on 300 agents, 512m; v1 native target 2,000 agents/1 km, stretch 10k headless only if measured; max visible full rigs ~60 high, ~30 medium, ~10 low; per-cell neighbour cap ~32 and deterministic candidate policy documented. Do not change biology silently to hit FPS.

| Scenario | Candidate acceptance |
|---|---|
| VS desktop medium | 60 fps median, p95 frame <= 25 ms, simulation tick p95 <= 8 ms at 300 agents |
| v1 desktop medium | 60 fps median, p95 frame <= 25 ms at 2,000 agents core with LOD; tick p95 <= 12 ms |
| Load/save | 512m VS load <= 10 s, save <= 2 s on baseline SSD; progress/cancel if slower |
| Memory | VS RSS <= 2 GB and GPU <= 2 GB, v1 <= 4 GB RAM/3 GB VRAM candidate |
| Speed | 5x achieved at 300 agents; 10x best effort; indicate actual speed |
| Stability | 2-hour interactive soak, 100k headless ticks; no crash/NaN, no unbounded memory growth (after warm-up <=10% over identical stationary sample) |
| Compatibility edition | 30 fps on named tested device, <=100 agents and simplified terrain/effects; not desktop parity promise |

Profile fixed seed camera path, warmup 30 s, sample 120 s x3; log median/p95/p99 frame & tick, CPU/GPU, active/visible agents, event queue, allocations, RSS/VRAM when available. Compare pre/post on same hardware/build quality. Profile hotspots, structure-of-arrays contiguous state, spatial bins, batched queries, time-sliced noncritical UI, pooled nodes, chunk bounds and reduced draw calls. Native core jobs after parity, deterministic reduction. No per-agent Node or physics body for distant agents; no O(N²) broad pair scan. Budget benchmark artifacts saved to CI; no performance claims from headless run alone. If budgets missed, narrow certified scope or quality and disclose.

## 8. Acceptance and testing strategy

| Suite | Required tests |
|---|---|
| Unit | RNG vectors, config schema invalids, grid bounds, resource saturation, no negative energy/health, movement finite, death once, parent cost, no double birth, inheritance/mutation bounds, utility tie breaks, lineage DAG, time pause/step |
| Property/fuzz | hundreds of seeded short runs/extreme valid configs, no invalid positions/NaN, resource allocation, cap enforcement, stable IDs, malformed saves/commands bounded, termination |
| Golden deterministic | same config/seed and command trace hashes match twice on certified build; different seed diverges, speed/render quality does not affect same tick; save→resume equals continuous; native/reference parity via canonical fixture |
| Integration | create/load/cancel world, user interventions logged, visual mapping matches sample grid, selection persists LOD, inspector events, timeline seeks/forks, mode permissions, research CSV schema and seeds |
| Ecology | baseline and stress replicate runs, meaningful variance, no resource duplication, extinction allowed, diversity correct, cap suppression visible; document calibration and limitations |
| UX | first run→tutorial→select→follow→pause→change→inspect graph→save→quit→load; remap, controller/keyboard, large text, reduced motion, all menu actions work, offline, invalid input/failure recovery |
| Visual | fixed reference camera frames at day/dusk/night, low/high quality, terrain seams/shore, fog, 3 archetypes at growth scales, gait and LOD, UI at 1280×720/1920×1080/ultrawide, no clipping/placeholder final audio/art |
| Security | no secret in repo/build, local paths only, malicious save/config rejects, CSV safety, dependencies/licences verified, crash logs redaction |
| Performance | baseline, stress, speed, save/load, long soak, headless batch, CPU/GPU budget with evidence |
| Release | clean machine install/launch/update, export templates matching; new world/save reload, controller, offline, uninstall leaves user save per documented policy; signed builds where required, checksums |

CI PR: lint/format, schema/assets validation, native compiler warnings and tests when introduced, Godot headless import/script tests with installed editor/template, golden runs, license scan. Main: packaged debug smoke and benchmark where hardware runner available; nightly longer seed/soak and reports. Release tag: matrix builds, manual real GPU smoke and device certification, artifact SHA-256, release notes/known issues and rollback. Never mark unexecuted tests green. No production claim until gates pass. Bug severity: P0 crash/data loss/security → stop release; P1 core workflow or simulation invariants → block; P2 quality/performance noncritical → documented with owner; P3 cosmetic → backlog. Reproduce with seed, run ID, config/model/build and expected/actual.

## 9. Implementation plan and dependencies

Effort estimates are planning ranges for a solo developer with Codex assistance, excluding unpredictable asset production/debugging; a polished release can take many months. Not a delivery commitment. Freeze previous gates before expanding.

| Phase | Deliverable | Depends | Effort |
|---|---|---|---|
| 00 | Repository audit, compatibility spikes, ADRs, doctor | none | 2–4 days |
| 01 | Boot, menus, input, test harness, slice graybox | 00 | 1–2 weeks |
| 02 | Reference kernel, commands, clock, seeded RNG, headless tests | 01 | 1–2 weeks |
| 03 | Terrain/grid, collision sampling, resources, weather | 02 | 1–3 weeks |
| 04 | Agent sensing, intents, steering, metabolism, death | 03 | 2–3 weeks |
| 05 | Genetics, birth, lineages, ecology scenarios | 04 | 2–3 weeks |
| 06 | 3D creature rigs, animation, cameras, LOD | 04–05 | 2–4 weeks |
| 07 | Creator UI, analytics, overlays, onboarding | 05–06 | 2–3 weeks |
| 08 | Persistence, recovery, deterministic replay/fork | 07 | 1–3 weeks |
| 09 | VS presentation polish, sound, tutorial, demo gate | 08 | 2–4 weeks |
| 10 | Measured native core migration and scaling | 09 | 3–6 weeks |
| 11 | Research batch CLI, controlled experiment UX/calibration | 10 | 2–4 weeks |
| 12 | Optional neuroevolution experiment | 11 | 2–5 weeks |
| 13 | Additional biomes, seasonal pressures, supported morphology variant | 11 | 3–6 weeks |
| 14 | Desktop optimization, accessibility/security/QA | 12 decision + 13 | 2–4 weeks |
| 15 | Desktop release candidate/packaging/certification | 14 | 1–3 weeks |
| 16 | Optional Survival + Documentary feature packs | 15 | gated post-v1 |
| 17 | Web/mobile compatibility prototype and certification | 15 | gated post-v1 |

**Milestones:** M0 tools verified (00); M1 deterministic graybox (03); M2 evolving system (05); M3 VS playable (09); M4 scalable research beta (11); M5 feature-complete desktop beta (13); M6 RC/release (15). Phases 12/16/17 are conditional, not prerequisites to proving core product.

## 10. Production management and risk

Work in branches per phase, small commits if requested/allowed, review diffs against baseline; never overwrite unrelated user changes. Keep docs/status.md with current phase, actual tool versions, executed commands/results, skipped tests and reason, known defects, decisions, evidence links, next task. Change request: reason, tradeoff, affected schemas/tests, migration strategy; if scientific semantics change increment model version. Schedule weekly playable build and seed regression, art review, profile review; cut optional features that threaten core gates. Prioritize deterministic model and visual storytelling over scope breadth.

| Risk | Mitigation / trigger |
|---|---|
| Feature explosion | VS only 3 archetypes, one biome; no full planet or civilization; phase gates |
| Simulation inconsistent/nondeterministic | isolated kernel, RNG, ordered events, fixed dt, golden traces; scoped guarantee |
| AI behavior uninteresting | inspect utilities, calibrated resource pressures, baseline scenarios, tests; optional neural later |
| Poor ecology / false scientific claims | explicit assumptions, multi-seed controls, visible uncertainty, no claims about real biology |
| Slow rigs or many agents | pooled visual LOD, chunked instancing, native only after profile |
| Native DLL/export issues | pin ABI/toolchains, reference fallback for new runs, real export spike, no unsafe mid-run swap |
| Dependency conflicts | minimal engine stack, adapters, verified matrix, fallback terrain |
| Unusable procedural anatomy | fixed rig topology, bounded genes, asset tests |
| Save corruption/upgrade | atomic checkpoints, versioned migration, backups and recovery |
| Unlicensed content | manifest, original/properly licensed assets, no unknown-license final files |
| Lack of GPU/device access | report not tested, keep platform provisional; certify separately |
| User confusion | tutorial, labelled controls, explanations/logs, accessibility, mode permissions |

## 11. Definition of done per phase

Working code integrated into the actual repo; feature is reachable from intended UI or documented CLI; error/empty/loading states and offline behavior; schemas validated; tests executed or missing environment clearly reported; no debug bypass, TODO masquerading as feature, fake data or uncontrolled asset downloads; profiling where relevant; screenshot/manual evidence where possible; docs and notices updated; no regressions in prior gates; report actual changed files, tests and outstanding issues; stop before next phase unless requested. A gate can fail without pretending completion. User chooses whether to proceed.

## 12. Final product acceptance

A clean Windows/Linux supported machine opens GENESIS with skippable cinematic and usable settings, creates a seeded basin in minutes, watches authentic simulated actions and reproduction, inspects an individual and its ancestry, changes climate in Creator mode with a logged intervention, compares real runs in Research mode, saves, restarts and restores, replays or branches, exports transparent metrics, and maintains certified performance without mandatory internet. Art, sound, UI and input meet reviewed quality checklist. All claims are supported by actual evidence or explicitly labelled untested. The product's unique value is the link between **evolutionary AI, explainable ecological rules and cinematic visualization**, not the size of the world.
