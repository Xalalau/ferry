import hashlib
import json
import os
from pathlib import Path

WORKSPACE = Path(os.environ["GITHUB_WORKSPACE"])
SOURCE = WORKSPACE / "source"
TEMP = Path(os.environ["RUNNER_TEMP"])
PRIVATE = TEMP / "ferry-timezones-release-private"
ARTIFACT = TEMP / "ferry-timezones-release-artifact"
INPUTS = TEMP / "ferry-timezones-release-inputs.json"
PIN = TEMP / "ferry-timezones-release-source-pin.json"
CERTIFICATE = TEMP / "ferry-timezones-release-certificate-sha256.txt"

def android_inputs():
    hashes = {}
    for path in sorted((SOURCE / "android").rglob("*")):
        relative = path.relative_to(SOURCE)
        if not path.is_file() or any(part in {".gradle", "build", ".kotlin"} for part in relative.parts):
            continue
        if path.name in {"local.properties", "signing.properties"}:
            continue
        hashes[relative.as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    assert hashes, "No Android source inputs"
    return hashes

def write_json(path, value):
    path.write_text(json.dumps(value, sort_keys=True, indent=2) + "\n")
