"""Check local procedural source hashes and the emitted life-1 scenario records."""
import hashlib
import json
import sys
from pathlib import Path

from jsonschema import Draft202012Validator

root = Path(__file__).resolve().parents[1]
manifest = json.loads((root / "content/manifest.json").read_text(encoding="utf-8"))
for entry in manifest["assets"]:
    source = (root / entry["filename"]).resolve()
    if not source.is_relative_to(root / "game"):
        raise ValueError("Outside project")
    if hashlib.sha256(source.read_bytes()).hexdigest().upper() != entry["sha256"]:
        raise ValueError(f"Mismatch for {source}")
schema = json.loads((root / "schemas/life-v1.schema.json").read_text(encoding="utf-8"))
Draft202012Validator.check_schema(schema)
validator = Draft202012Validator(schema)
tested = 0
for line in Path(sys.argv[1]).read_text(encoding="utf-8-sig").splitlines():
    if line.startswith("REPLICATE "):
        config = json.loads(line.removeprefix("REPLICATE "))["config"]
        validator.validate(config)
        for fields in ({"preset": 5}, {"counts": [400, 0, 0]}, {"drought": not config["drought"]}):
            if validator.is_valid(config | fields):
                raise ValueError("Invalid record accepted")
        tested += 1
if not tested:
    raise ValueError("No emitted records")
print(f"Verified {len(manifest['assets'])} procedural sources, {tested} records and {tested*3} invalid variants")
