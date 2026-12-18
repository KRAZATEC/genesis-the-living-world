# 0003 • Desktop first

Windows x64 is the local engineering target. Linux x64 needs a separate build and device test. Require signing and hardware checks for macOS. Web and mobile need separate approval, renderer and extension tests, storage and input checks. Their provisional budget is 30 fps with at most 100 agents. No target is release certified.

The vertical slice covers one 512 m basin and 150–300 agents across three archetypes. Keep simulation independent of visibility. Proposed medium 1080p budgets on a six-core desktop with 16 GB RAM, GTX 1660-class 6 GB and SSD follow.

| Target | Slice at 300 | Native v1 at 2,000 on 1 km |
|---|---|---|
| Median fps / p95 frame | 60 / ≤25 ms | 60 / ≤25 ms |
| p95 tick | ≤8 ms | ≤12 ms |
| RSS / VRAM | ≤2 / 2 GB | ≤4 / 3 GB |

Aim for ≤10 s load and ≤2 s save in the slice, 5× achieved and 10× best effort. Budget about 60/30/10 full rigs on high/medium/low. A 10,000 agent headless run is a stretch goal only. Compare fixed seed, camera, settings, hardware and build after 30 s warm-up with three 120 s samples. Record p50/p95/p99, memory, visible and active counts, allocations, queues and achieved speed. Require two hours interactive and 100,000 headless ticks with no crashes or invalid values and ≤10% stationary memory growth after warm-up. None measured in Phase 00.
