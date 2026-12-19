"""Negative fixtures for the external measurement checks."""
import json
import tempfile
import unittest
from pathlib import Path

from analyze import analyze
from check_soak import inspect
from check_performance import evaluate


class Reports(unittest.TestCase):
    def test_performance_budgets_and_repeats(self) -> None:
        rows = ["INITIAL_POPULATION [230, 35, 35]", "PROFILE_VIEWPORT (1920, 1080) scale 0.75 focus true"]
        for i in range(1, 4):
            rows.append("BASIN_PROFILE " + json.dumps(dict(trial=i, p50_ms=15, p95_ms=26 if i == 2 else 22,
                                                         p99_ms=30, frames=7000, duration_s=120, ticks=1200)))
        rows.append("BASIN_UI_RESULT checks=7 failures=0")
        profile = "\n".join(rows)
        timing = "combined us p50 5000 p95 8000 p99 14000 hash " + "a"*64
        result = evaluate(profile, [timing, timing.replace("8000", "8001")])
        self.assertFalse(result["frame_budget"])
        self.assertFalse(result["tick_budget"])
        self.assertTrue(evaluate(profile, [timing])["tick_budget"])
        with self.assertRaises(ValueError):
            evaluate(profile, [timing, timing[:-1] + "b"])
        with self.assertRaises(ValueError):
            evaluate("\n".join(rows[:-1]), [timing])

    def setUp(self) -> None:
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.path = Path(directory.name) / "sample.txt"

    def test_soak_rejects_lost_group(self) -> None:
        for group in ["[100, 200, 0]", "[0, 200, 100]", "[100, 0, 200]"]:
            self.path.write_text(
                f"SOAK 1000 population {group} births 0 deaths 0 stock 5 memory 6 ms 9\n"
                f"SOAK_DONE {'a'*64}\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                inspect(self.path, 1000)

    def test_incomplete(self) -> None:
        self.path.write_text("SOAK_DONE " + "b"*64, encoding="utf-8")
        with self.assertRaises(ValueError):
            inspect(self.path, 1000)

    def test_paired_counts(self) -> None:
        rows = []
        for seed in ["14", "15"]:
            for preset in [0, 4]:
                n = 300 if not preset else 295
                rows.append({"config": {"model": "life-1", "counts": [230,35,35],
                                        "preset": preset, "seed": seed},
                             "metrics": {"tick": 10, "counts": [n-70,35,35], "sample": n,
                                         "births": 0, "deaths": 300-n}})
        report = {"seeds":["14","15"],"ticks":10,"treatment":4,"rows":rows,"complete":True,"version":1}

        def write() -> None:
            self.path.write_text("EXPERIMENT " + json.dumps(report), encoding="utf-8")

        write()
        self.assertEqual(analyze(self.path)["population_change"], [-5, -5])
        self.path.write_text(json.dumps(report, indent=2), encoding="utf-8")
        self.assertEqual(analyze(self.path)["mean"], -5)
        for malformed in ({"canceled": True}, {"completed_runs": 2}, {"ticks": 11}, {"unfinished_ticks": 1}):
            self.path.write_text(json.dumps(report | malformed), encoding="utf-8")
            with self.assertRaises(ValueError):
                analyze(self.path)
        rows[0]["metrics"]["counts"] = [300, -1, 1]
        write()
        with self.assertRaises(ValueError):
            analyze(self.path)
        rows[0]["metrics"]["counts"] = [230, 35, 35]
        rows[0]["metrics"]["sample"] = 299
        write()
        with self.assertRaises(ValueError):
            analyze(self.path)
        rows[0]["metrics"]["sample"] = 300
        report["complete"] = False
        write()
        with self.assertRaises(ValueError):
            analyze(self.path)
        report["complete"] = True
        report["seeds"][0] = "=1+1"
        write()
        with self.assertRaises(ValueError):
            analyze(self.path)


if __name__ == "__main__":
    unittest.main()
