"""Evaluate packaged QA logs separately from process success and rendering continuity."""
import argparse
import json
import math
import re
from pathlib import Path


def read_log(path: Path) -> str:
    if path.stat().st_size > 2_000_000:
        raise ValueError("Oversized QA log")
    text = path.read_text(encoding="utf-8-sig")
    if "NATIVE true" not in text or any(key in text for key in ("WARNING:", "ERROR:")):
        raise ValueError(f"Missing native library or runtime error in {path}")
    return text


def evaluate(profile: str, timings: list[str]) -> dict:
    if not re.search(r"^BASIN_UI_RESULT checks=[1-9]\d* failures=0", profile, re.M):
        raise ValueError("Incomplete profile")
    if "INITIAL_POPULATION [230, 35, 35]" not in profile or "PROFILE_VIEWPORT (1920, 1080) scale 0.75" not in profile:
        raise ValueError("Unexpected profile settings")
    trials = [json.loads(line[14:]) for line in profile.splitlines() if line.startswith("BASIN_PROFILE ")]
    if [row["trial"] for row in trials] != [1, 2, 3]:
        raise ValueError("Expected three ordered trials")
    frames_ok = True
    for row in trials:
        p50, p95, p99 = (row[k] for k in ("p50_ms", "p95_ms", "p99_ms"))
        if not (0 < p50 <= p95 <= p99 and math.isfinite(p99) and row["frames"] > 0
                and row["duration_s"] >= 120 and row["ticks"] >= 1190):
            raise ValueError("Invalid trial")
        frames_ok &= p50 <= 16.67 and p95 <= 25
    samples = []
    hashes = set()
    for log in timings:
        matches = re.findall(r"^combined us p50 (\d+) p95 (\d+) p99 (\d+) hash ([a-f0-9]{64})$", log, re.M)
        if len(matches) != 1:
            raise ValueError("Invalid tick measurement")
        a, b, c, digest = matches[0]
        if not 0 < int(a) <= int(b) <= int(c):
            raise ValueError("Invalid percentiles")
        samples.append(int(b) / 1000)
        hashes.add(digest)
    if len(hashes) != 1:
        raise ValueError("Missing or inconsistent state digest")
    return dict(frame_budget=frames_ok, tick_budget=all(x <= 8 for x in samples),
                tick_p95_ms=samples, frame_p95_ms=[row["p95_ms"] for row in trials], digest=hashes.pop())


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("profile", type=Path)
    parser.add_argument("timing", type=Path, nargs="+")
    args = parser.parse_args()
    result = evaluate(read_log(args.profile), [read_log(path) for path in args.timing])
    print(json.dumps(result))
    raise SystemExit(0 if result["frame_budget"] and result["tick_budget"] else 1)
