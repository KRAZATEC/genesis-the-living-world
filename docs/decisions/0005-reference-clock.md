# 0005 • Phase 02 reference clock

Accepted for the Windows reference build. The Phase 01 visual timer has been replaced. A single SimulationPort owns the kernel for one active world. The presentation host measures elapsed time, accepts controls and passes active integer microseconds to the port. Domain code has no access to scene objects, wall time, global random state or graphics. The scene presents the probe angle and owns the trigonometry. It never writes a frame.

## Protocol v1

[JSON Schema](../../schemas/clock-v1.schema.json) describes the clock-1 subset. The in-process [contract](../../game/domain/contract.gd) checks input shapes, exact keys, types, numeric bounds, run scope and scheduling constraints before allocation. Network and file ingestion are outside this phase. Pass parsed data, with decimal strings for identifiers and seeds. Whole, finite JSON numbers within the indicated small bounds are normalized to integers. No leading zeroes except zero itself. Seed and event cursor allow zero. Other IDs start at one. The maximum is 9223372036854775807. Sequences and ticks are bounded to 2147483647.

| SimulationPort operation | Behavior |
|---|---|
| create_world(config) | Start at tick 0 with an empty queue and event log. Contract.config("101") creates the default 600 s day, 100 ms tick and seed 101. Day duration is 1–86400 s. |
| reset(config), dispose() | Validate before replacement. Successful creation increments the port-local run ID. Dispose releases the kernel. These are lifecycle operations outside the queue. |
| enqueue(command) | A valid fixture request returns QUEUED with target and sequence. An immediate rejection returns a reason code without consuming sequence or mutating state. Observe the APPLIED receipt through read_events. |
| advance_ticks(n) | Advance 1–10000 whole ticks without wall time in CLI mode. Does not change the presentation accumulator. |
| pump(delta_us) | Host scheduler accepts integer intervals of 0–86400000000 µs. It charges requested speed, services at most 16 ticks and keeps remaining work, even across pause. Pass 0 to service debt. |
| set_speed(multiplier), set_paused(bool), step() | Speeds 1, 2, 5, 10. Pausing blocks scheduled advancement. Step commits exactly one additional tick while paused, preserving fractional credit. |
| timing() | Interpolation alpha, paused flag, speed, whole backlog and achieved multiplier (committed ticks × 100000 / active µs over a window of at least 1 s). −1 means insufficient data. Reset measurement on speed or hold changes. |
| read_frame(previous=false) | Stable, recursively read-only view of the last two ticks. Tick zero initially supplies both frames. Frame data is for presentation and lacks checkpoint data. |
| read_metrics() | Latest immutable sample, at tick zero and every ten ticks. Counts applied commands, fixture markers and evicted receipts only. |
| read_events(cursor, limit=32) | Cursor is the last event ID seen, initially "0". Returns up to 64 immutable events, next_cursor and code. Retains 256. STALE_CURSOR reports oldest_cursor for explicit recovery. |
| state_hash() | SHA-256 of the current canonical domain state, empty string when disposed. |

## Ordering and bounded work

Accept strictly increasing sequence numbers, allowing gaps. Queue at most 128 commands targeting the next 1–6000 ticks. Order by target tick then sequence. Reserve marker IDs at acceptance to reject duplicates, including pending spawns. Lifetime cap is 64 markers. No markers are spawned by the UI. The source fixture has two test operations. Configure sets the probe increment to 1–100000 microradians per tick (default 38000). Spawn creates an inert marker at integer x/z millimetres in [0,512000). These test the protocol without making population or biological claims.

1. Increment the authoritative tick. Apply all due commands, append their receipts and assign consecutive event IDs.
2. Advance the probe stream and angle once. Advance each marker stream once in numeric ID order, including new markers.
3. Publish the immutable frame and any due metrics. The renderer interpolates previous to current with fractional credit. Hold and step present the committed phase. Reduced motion freezes presentation only.

Failures include BAD_CONFIG, ALREADY_ACTIVE, NO_WORLD, BAD_ENVELOPE, WRONG_RUN, BAD_SEQUENCE, BAD_TICK, BAD_SOURCE, UNKNOWN_COMMAND, BAD_PAYLOAD, QUEUE_FULL, DUPLICATE_ID, ENTITY_LIMIT, BAD_PAGE, STALE_CURSOR, BAD_SPEED, BAD_DELTA, BAD_COUNT, TICK_LIMIT, PAUSED and NOT_PAUSED. Time-control methods return a string code. Receipt and page methods return dictionaries with code. Only validated commands are queued. Dispose or reset ends the old run and its pending work.

## Repeatability scope

Stream seed = 1 + (first eight hex digits of SHA-256 of UTF-8 clock-1/{seed}/{system}/{id}, parsed as unsigned hex, modulo 2147483646). Use probe/0 for the system stream and marker/{id} for each fixture. Next state = (48271 × state) mod 2147483647. For seed 101 the first four probe states including the initial one are 281679796, 1246463559, 1993118490, 407761543. Marker 2 starts at 949705285 and marker 10 at 1562126124. This generator is for repeatable tests only.

Hash compact UTF-8 JSON with recursively sorted ASCII dictionary keys and integer model numbers. Include normalized config, current frame (including run ID and event cursor), system stream, phase increment, sequence watermark and ordered pending commands. Frame entities include their streams. Exclude retained diagnostic pages, previous frame, UI, wall-time debt, speed and sample windows. Compare identical run IDs, config, commands, tick, model, Godot build and platform. The hash is a regression oracle. No checkpoint equivalence, cross-build or cross-platform replay guarantee yet.

The [golden test](../../game/tests/reference.gd) starts a fresh port per trace. Sequence 1 sets increment 20000 at tick 3. Sequences 2 and 3 spawn IDs 10 and 2 at tick 2, x_mm equal to ID and z_mm 100. At tick 100 the angle must be 2036000 µrad. Independent Python standard-library calculations used modular exponentiation and sorted compact JSON for both initial and final digests. Change model version and document the reason before changing goldens.
