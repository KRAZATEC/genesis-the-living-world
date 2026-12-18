# ADR 0009 • Preview storage, interventions and presentation

Windows x64 development scope, Godot 4.7.2, life-1.1.2.

## Retired animals

The previous 100,000-tick run retained 7,000 dictionaries with nested arrays and strings. Only living records need in-place mutation. A death now replaces that entry with a packed array of integers. The first twelve integers are kind, generation, birth tick, death tick, cause index, two numeric parent IDs (zero for founders), and five loci. Each subsequent triple stores a locus index and both allele values. The codec operates only on records produced by the model or validated by the checkpoint decoder. Reads, exports and saves reconstruct named fields and decimal IDs. The public checkpoint and model rules remain unchanged for existing commands. No ancestor is pruned. The 50,000 lifetime record limit remains.

## Creator intervention

The additive life-1 command `transplant` requires exactly three integer payload fields. The origin and destination are distinct cell indices 0–16383. The amount_mbu is 1–100,000 milli-biomass units. The UI requests 1,000. Only Creator can queue the command. At application time either both balances change by equal and opposite amounts or neither changes and the receipt is STOCK_OR_SPACE_LIMIT. No seeds, renewal or consumption counters change. No earlier build can be assumed to recognize a trace containing this command. Keep the newer executable with those saves.

## Frame scheduling

At 1× in the interactive world, the host can dispatch one due tick to the Godot worker pool. While it runs, only the last frozen frame pair and metrics are exposed for rendering. The pending tick remains in the accumulator until the main thread joins the job. Commands, inspection, pause, saves, disposal and loss of focus synchronize with the writer. When more than a tick is due the original bounded batch path catches up. Higher speeds, the opening and the direct headless runner retain synchronous scheduling. A profile of worker elapsed time includes scheduling interruptions and is distinct from time blocked on the display thread.

## Saves

The main thread captures a tick image, computes its hash and detaches the nested arrays before starting the writer. JSON encoding, file I/O, verification in a fresh port and rotation occur on the worker for autosaves. Only one automatic writer can run per session. Menu and exit paths join it. Starting a thread can fail, in which case the operation runs synchronously. Manual saves still block. Capture costs grow with retained history.

The writer reserves a slot by exclusively creating its adjacent .writing directory. Failed reservations leave the previous file alone. The former primary must pass restoration before replacing the backup. A checksum is an integrity check and provides no authentication. The size limit is 32 MiB. The test simulates contention by holding the reservation. Process death during replacement and real disk exhaustion require independent fault tests.

## Recovery

If a save reports a lock, close all GENESIS instances before inspecting its user data directory. Back up the slot, .bak and any .tmp together. An interrupted write may have left an empty .writing directory. Only after verifying that no writer remains, rename that empty directory to a unique recovery name. Open Archives and verify the last good save before taking further action. Never promote a partial temporary file blindly. Locks are per slot and do not govern settings or exports.

## Presentation

Medium keeps the 75% linear world scale. Low and medium temperate and arid plants use 12 triangles per crown instead of 60. The cold mesh is unchanged. The directional shadow atlas is 1,024 pixels across tiers. Geometry near the camera uses an expanded view cone, with the selected subject exempt from culling. The gait integrates observed travel between available snapshots. Fast-forward may omit intermediate visual strides. Feet sample the landscape independently. Follow audio uses generated mono PCM connected to the SFX bus and text cues. The new 90 fps cap and disabled V-Sync can increase power use and allow tearing. The previous fallback to synchronized presentation is documented in the test report.

## Data boundaries

Preferences v2 add eight keyboard bindings. When no v2 file exists the original ten bindings are validated with the new defaults. Saving writes a separate v2 file. The field guide stores completion separately. Bookmarks are per world session. Research reports freeze completed rows and include cancellation and progress fields. Only complete matched pairs qualify for analysis. No binaries, dependencies or third-party media are introduced by these decisions.
