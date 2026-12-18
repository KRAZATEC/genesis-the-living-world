# GENESIS — Repository instructions for Codex

Read docs/blueprint.md and the requested phase in docs/prompts.md before implementation. Read docs/status.md and all applicable nested AGENTS.md. Treat current repository state as truth: inspect, do not overwrite existing work or assume files exist. If blueprint differs from working code, propose a non-destructive migration and document the decision. Do not execute later phases without explicit instruction.

## Procedure
1. Read git status/diff (if a repo), existing README, settings, tests, versions, dependencies; inventory real capabilities and user changes. Never reset, force push, delete unrelated files, publish, install system software, purchase assets or expose secrets without permission.
2. Give concise phase plan and assumptions. Reuse existing implementations. Check dependency README/tag/license and exact platform support before introducing; pin versions with source and fallback. If no network/tool/engine, record blocker and use safe local alternative; do not invent verification.
3. Implement the smallest coherent working path with error/loading/empty states and testable contracts. No placeholder stats, fake AI, hardcoded successful tests, mock production functionality or TODOs passed off as finished. Keep optional features disabled unless approved/gated.
4. Run relevant existing and new tests. Check actual UI with runtime screenshots/video if available; inspect visual quality, input, edge cases, resolution. Headless does not certify graphics. Profile on same hardware and seed; report actual values or not measured.
5. Update docs/status.md and ADRs with commands, actual outputs, versions, changed files, remaining issues, asset sources, test evidence, next gate. Distinguish PASS, FAIL, NOT RUN and why. Stop at phase boundary and report.

## Architecture and quality
- Godot stable pinned + matching export templates; GDScript UI/reference; C++ kernel only after vertical slice profiling/parity. Domain rules do not depend on Nodes, renderer, OS time, physics motion, GPU or LLM. One authoritative fixed tick, seeded RNG, ordered commands, immutable snapshots, visual interpolation. Never skip ticks or alter model rules for graphics quality.
- Keep IDs stable, quantities/unit names explicit, bounded config, finite values, resource/energy invariants, lineage events, versioned serialization. Reject malformed data; no unsafe deserialization/eval. Same-version same-build replay scope unless proven broader. Separate learning from inheritance; no fabricated scientific claims.
- Godot scene/GPU changes main thread; pure data workers only, deterministic merges. Broad phase by cell/grid, no all-pairs scans, avoid all-agent Nodes; batched LOD/visibility and pools. Native data arrays and no per-agent bridge calls.
- Preserve accessible, responsive UX: readable contrast, focus, remap, reduced motion, logical panels, meaningful labels, no inert controls. Original visuals only; no unlicensed assets or cloned game interfaces. Manifest rights before shipping.
- Local-first/offline. No paid or external AI service as core requirement. No credentials in code or saves. Validate file sizes/paths/versions, safe CSV, backups. Do not publish artifacts automatically.
- Style: typed GDScript where feasible, small cohesive modules, clear names, no giant globals; C++ RAII, warnings, deterministic math; Python type hints, locked optional env. Tests beside contracts. Add comments explaining nonobvious model decisions, not restating code.
- Keep user-facing release status honest; experimental platforms and modes are separate. All targets are budgets until measured.

## Gate report template
Phase / baseline commit (if available) / versions:
Summary and changed files:
Implemented user workflow:
Commands and PASS/FAIL/NOT RUN:
Determinism, visuals, performance evidence:
Issues, blockers, known limitations:
ADR/schema/license changes:
Gate: PASS / FAIL / PARTIAL (reason)
Next recommended phase (do not start without instruction):
