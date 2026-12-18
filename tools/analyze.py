"""Check the engine's paired-seed report and compare independent reference hashes."""
import json
import statistics
import sys
from pathlib import Path


def records(path: Path, prefix: str) -> list[dict]:
    if path.stat().st_size > 4_000_000:
        raise ValueError("Oversized output")
    text = path.read_text(encoding="utf-8-sig")
    if prefix == "EXPERIMENT " and text.lstrip().startswith("{"):
        return [json.loads(text)]
    return [json.loads(line.removeprefix(prefix)) for line in text.splitlines() if line.startswith(prefix)]


def analyze(path: Path, reference: Path | None = None) -> dict:
    report, = records(path, "EXPERIMENT ")
    seeds = report["seeds"]
    rows = report["rows"]
    if (report["complete"] is not True or report.get("canceled", False) is not False or
            report["version"] != 1 or type(report["treatment"]) is not int or
            type(report["ticks"]) is not int or not 10 <= report["ticks"] <= 10000 or report["ticks"] % 10 or
            not isinstance(seeds, list) or not isinstance(rows, list) or
            any(not isinstance(s, str) or not s.isascii() or not s.isdecimal() or
                len(s) > 19 or str(int(s)) != s or int(s) >= 2**63 for s in seeds) or
            report.get("completed_runs", len(rows)) != len(rows) or report.get("unfinished_ticks", 0) != 0 or
            not 1 <= len(seeds) <= 12 or len(set(seeds)) != len(seeds) or
            len(rows) != len(seeds)*2 or report["treatment"] not in (1, 2, 3, 4)):
        raise ValueError("Invalid or incomplete pairing")
    oracle = {}
    if reference:
        for item in records(reference, "LIFE_RUN "):
            key = item["seed"], item["preset"], item["ticks"]
            if oracle.setdefault(key, item["hash"]) != item["hash"]:
                raise ValueError("Repeat mismatch")
    counts = []
    for index, row in enumerate(rows):
        config, metrics = row["config"], row["metrics"]
        n = metrics["sample"]
        seed = seeds[index//2]
        preset = report["treatment"] if index % 2 else 0
        if (config["seed"] != seed or
                config["model"] != "life-1" or config["counts"] != [230, 35, 35] or
                config["preset"] != preset or metrics["tick"] != report["ticks"] or
                not isinstance(metrics["counts"], list) or len(metrics["counts"]) != 3 or
                any(type(x) is not int or x < 0 for x in [*metrics["counts"], n, metrics["births"], metrics["deaths"]]) or
                n > 1000 or sum(metrics["counts"]) != n or
                n != 300 + metrics["births"] - metrics["deaths"]):
            raise ValueError("Bad replicate")
        if reference and oracle[seed, preset, metrics["tick"]] != row["hash"]:
            raise ValueError("Reference mismatch")
        counts.append(n)
    diff = [b-a for a, b in zip(counts[::2], counts[1::2])]
    return {"pairs": len(diff), "population_change": diff, "mean": statistics.mean(diff),
            "median": statistics.median(diff),
            "sample_variance": statistics.variance(diff) if len(diff)>1 else None}


if __name__ == "__main__":
    print(json.dumps(analyze(*map(Path, sys.argv[1:]))))
