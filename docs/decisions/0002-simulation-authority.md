# 0002 • One writer per world

Accepted design. Implementation and schemas begin later. UI, scenes and batch tools call SimulationPort. Adapters submit validated commands to one pure kernel. No Nodes, wall time, graphics, physics or external inference in rules. Commands sort by target tick and sequence. Reject invalid ranges, duplicate sequences and nonfinite values. Persist unique 64-bit IDs and seeds as decimal strings in JSON.

Use integer ticks of 0.1 simulated seconds, 6,000 ticks per default day. Pause freezes state and step advances once. Bound work per frame and show achieved speed without dropping ticks. Interpolate immutable frames, initially published at 10 Hz. Sample metrics every 10 ticks. Use keyed world/system/entity random streams with test vectors and deterministic merges. Keep scene and GPU work on the main thread.

The basin uses x/z in metres over [0,512), y in metres, temperature in °C, distinct abstract energy, health and biomass stocks. Floor each horizontal coordinate divided by 4 to address 128 × 128 cells. Canonical height and habitat drive navigation and presentation. Refresh plants every 10 ticks with explicit renewal, bounded withdrawal and zero-capacity handling.

Apply commands, update weather/resources and spatial bins, sense from a common snapshot, choose intents, move, resolve claims, apply costs, finalize deaths and births, then publish events, metrics and hashes. Bound candidates around 32 per cell with stable distance/ID ties. No global pair scans. Debit parental costs once and admit offspring for the next tick. Count actual events. The proposed 1,000-agent experiment guard logs suppressed births. Learning remains separate from inheritance.

Scope replay to identical kernel, build, platform, numerical behavior, configuration, weights and trace. Exclude presentation from hashes. Require repeat runs, speeds, graphics settings, checkpoint restoration and replay to agree before promising determinism. This simplified model makes no real-world biological predictions.
