import hashlib
import json
import os
from pathlib import Path
import re
import shutil

expected_head = os.environ["HEAD_SHA"]
expected_base = "ce377d0795f7665b83c8f5d5a668a06484d04855"
assert re.fullmatch(r"[0-9a-f]{40}", expected_head), "Use an exact published product SHA"
assert os.environ["ACTUAL_HEAD"] == expected_head, "Candidate checkout differs from requested SHA"
assert os.environ["ACTUAL_BASE"] == expected_base, "Before must be the exact upstream commit"
assert os.environ["ACTUAL_REVIEW"] == os.environ["GITHUB_SHA"], "Harness checkout differs from workflow SHA"

out = Path(os.environ["RUNNER_TEMP"]) / "ferry-android-timezone-evidence"
out.mkdir(parents=True, exist_ok=True)
fixture = Path("review/theme-validation/android-timezones/TimeZoneComparisonCaptureTest.kt")
digest = hashlib.sha256(fixture.read_bytes()).hexdigest()
for role in ("base", "head"):
    target = Path(role) / "android/app/src/test/java/com/max1874/ferry" / fixture.name
    assert not target.exists(), "Comparison fixture must remain outside product branches"
    shutil.copy2(fixture, target)
    assert hashlib.sha256(target.read_bytes()).hexdigest() == digest
record = {
    "before_repository": "max1874/ferry",
    "before_commit": expected_base,
    "after_repository": "Xalalau/ferry",
    "after_commit": expected_head,
    "workflow_commit": os.environ["GITHUB_SHA"],
    "run_id": os.environ["GITHUB_RUN_ID"],
    "fixture_sha256": digest,
    "fixture": fixture.name,
    "renderer": "Robolectric SDK 36 Native Graphics, 360 x 900 dp, UTC host zone",
    "comparison": "Same external fixture and server JSON, rendered independently from upstream and candidate.",
    "demonstrations": "Candidate-only screenshots show UTC versus device override; these are not upstream Before images.",
    "limitations": "Synthetic content and transport; real production Android UI. Not physical-device or LAN end-to-end acceptance."
}
(out / "source-inputs.json").write_text(json.dumps(record, indent=2) + "\n")
print(json.dumps(record, indent=2))
