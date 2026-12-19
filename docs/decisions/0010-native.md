# ADR 0010 • Native ecology and close-range subjects

Accepted for Windows x64 engineering builds, 19 December 2026. Baseline 9e616fd.

## Why change

The prior [packaged repeat](../preview-report.md) took 15.578 ms at p95 per single tick against an 8 ms target. The reference implementation remains essential for comparison. The earlier distance meshes also lost facial and locomotion detail in follow mode.

## Ownership

The port chooses an implementation at world creation. A source-only checkout has no generated extension. A verified native installation registers GenesisKernel. Creation fails if native is required but unavailable. Once selected, a failed native operation faults the run and prevents saving. The port keeps the existing single writer and the same publication barriers.

The GDScript kernel owns command ordering, weather, time, records, save format and frozen views. The C++20 library consumes a dense ordered copy of the living population, carcasses and grid data. It handles sensing, movement, intake, predation, upkeep, mortality and inherited traits. Growth uses a separate batch every tenth tick. The bridge returns updates and ordered events. Row boxing and snapshot assembly remain measurable costs. There is no independent native save writer.

The 16 m spatial grid retains the reference ordering, 32 entries per bucket and 64 inspected candidates per search. The first adapter diverged on orientation. A table of 6,485 single-precision host rotations avoids differences in trigonometric implementations. The portable core has no Godot dependency. Strict FP is required. Evidence covers the pinned Windows build only.

## Correctness boundary

A long run exposed a pairing initiator that retired earlier in the same tick. Both implementations now exclude it. This changes possible descendants. Model life-1.1.3 keeps archive schema 2 and uses a separate manual slot and derived backups. Old data stays on disk. No automatic conversion or cross-version replay. Never edit the build tag to bypass this check.

## Assets and packaging

Use project-authored skinned GLBs for nearby animals. A bounded pool reuses models by species. Terrain slope, stride, body size and coat tint come from the presentation frame. Mid and far tiers retain instanced geometry. Selection reserves a near slot. Presentation never writes simulation state.

Build from the pinned bindings and isolated SCons install described in the [README](../../README.md). Generated DLLs are ignored. QA exports must load the corresponding DLL when enabled. Keep the [MIT notice](../../native/GODOT_CPP_LICENSE.md). To roll back, close the editor, move the generated game/bin directory outside game and reimport the project. Continue only with a verified matching model version.

[Measurements, evidence and release limits](../native-report.md)
