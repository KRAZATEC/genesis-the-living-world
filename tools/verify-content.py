"""Check local procedural source hashes and the emitted life-1 scenario records."""
import hashlib
import json
import struct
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
rigs = json.loads((root / "content/creatures.json").read_text(encoding="utf-8"))
author = root / "tools/author_creatures.py"
if rigs["source"] != "tools/author_creatures.py" or hashlib.sha256(author.read_bytes()).hexdigest() != rigs["source_sha256"]:
    raise ValueError("Creature source mismatch")
names = ["Dawncrest", "Emberstride", "Tideback"]
if rigs["names"] != names or len(set(rigs["clips"])) != 10:
    raise ValueError("Unexpected rig inventory")
for name, asset in zip(names, rigs["assets"], strict=True):
    filename = f"game/creatures/{name}.glb"
    data = (root / filename).read_bytes()
    if filename != asset["filename"] or hashlib.sha256(data).hexdigest() != asset["sha256"]:
        raise ValueError(f"Changed asset {name}")
    magic, version, size, length, chunk = struct.unpack_from("<4sIII4s", data)
    if (magic, version, size, chunk) != (b"glTF", 2, len(data), b"JSON"):
        raise ValueError(f"Invalid GLB header {name}")
    gltf = json.loads(data[20:20+length])
    triangles = sum(gltf["accessors"][part["indices"]]["count"] // 3
                    for mesh in gltf["meshes"] for part in mesh["primitives"])
    if not (0 < triangles == asset["triangles"] <= 5000 and len(gltf["skins"][0]["joints"]) == asset["bones"] == 8
            and sorted(a["name"] for a in gltf["animations"]) == sorted(rigs["clips"])):
        raise ValueError(f"Unexpected geometry or animation inventory {name}")
    print(name, triangles, "triangles, 8 joints, 10 clips")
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
