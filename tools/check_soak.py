"""Verify balances, monotonic clocks and persistence of each founder group."""
import argparse
import json
import re
from pathlib import Path

ROW = re.compile(
    r"SOAK (\d+) population \[(\d+), (\d+), (\d+)\] births (\d+) deaths (\d+) "
    r"stock (\d+) memory (\d+) ms (\d+)"
)


def inspect(path: Path, ticks: int) -> dict:
    if path.stat().st_size > 2_000_000:
        raise ValueError("Oversized log")
    text = path.read_text(encoding="utf-8-sig")
    if "ERROR:" in text or "WARNING:" in text or "EXTINCTION" in text:
        raise ValueError("Run flagged a problem")
    hashes = re.findall(r"^SOAK_DONE ([a-f0-9]{64})$", text, re.MULTILINE)
    if len(hashes) != 1:
        raise ValueError("Missing or repeated final hash")
    groups = []
    memory = []
    previous = (0, 0, 0)
    for line in text.splitlines():
        if not line.startswith("SOAK "):
            continue
        match = ROW.fullmatch(line)
        if not match:
            raise ValueError(f"Invalid sample {line}")
        tick, grazer, hunter, scavenger, births, deaths, stock, size, ms = map(int, match.groups())
        row = grazer, hunter, scavenger
        if tick != (len(groups)+1)*1000 or min(row) < 1 or sum(row) > 1000:
            raise ValueError(f"Missing group or sample at {tick}")
        if sum(row) != 300+births-deaths or stock > 16384*100000:
            raise ValueError(f"Invalid accounting at {tick}")
        if any(a < b for a, b in zip((births, deaths, ms), previous)):
            raise ValueError(f"Counter fell at {tick}")
        previous = births, deaths, ms
        groups.append(row)
        memory.append(size)
    if len(groups)*1000 != ticks or not groups:
        raise ValueError("Wrong duration")
    return {"ticks": ticks, "samples": len(groups), "minimum_each": list(map(min, zip(*groups))),
            "maximum_each": list(map(max, zip(*groups))), "last": groups[-1],
            "births": previous[0], "deaths": previous[1], "duration_ms": previous[2],
            "memory_first": memory[0], "memory_last": memory[-1], "peak_sample": max(memory),
            "hash": hashes[0]}


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("path", type=Path)
    parser.add_argument("--ticks", type=int, default=100000)
    args = parser.parse_args()
    print(json.dumps(inspect(args.path, args.ticks)))
