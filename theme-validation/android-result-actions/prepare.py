"""Pin the two product sources; add an identical test fixture only to upstream src/test."""
import hashlib
import json
import os
import re
import shutil
from pathlib import Path

BASE = "b0d88ffbc9d8fc315b9b63d6adab9ee16f2750cd"
EVIDENCE = Path(os.environ["RUNNER_TEMP"]) / "ferry-android-result-actions-evidence"
EVIDENCE.mkdir(parents=True, exist_ok=True)

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def product_files(root):
    files = list((root / "android/app/src/main").rglob("*"))
    files += list((root / "android/gradle").rglob("*"))
    files += [root / name for name in ("android/app/build.gradle.kts", "android/build.gradle.kts", "android/settings.gradle.kts", "android/gradle.properties", "android/gradlew")]
    return {str(path.relative_to(root)): sha(path) for path in sorted(files) if path.is_file()}

head_sha = os.environ["HEAD_SHA"]
assert re.fullmatch(r"[0-9a-f]{40}", head_sha), "An exact published product SHA is required"
assert os.environ["ACTUAL_HEAD"] == head_sha, "Candidate checkout mismatch"
assert os.environ["ACTUAL_BASE"] == BASE, "Upstream checkout mismatch"
assert os.environ["ACTUAL_REVIEW"] == os.environ["GITHUB_SHA"], "Workflow checkout mismatch"
head, base = Path("head"), Path("base")
harness = Path("review/theme-validation/android-result-actions/ResultMessageActionsUiTest.kt")
package = Path("android/app/src/test/java/com/max1874/ferry")
head_test, base_test = head / package / harness.name, base / package / harness.name
assert sha(head_test) == sha(harness), "Reviewed test fixture differs from the candidate source"
assert not base_test.exists(), "Upstream unexpectedly contains this task's new fixture"
head_before, base_before = product_files(head), product_files(base)
shutil.copy2(harness, base_test)
assert product_files(head) == head_before and product_files(base) == base_before
assert sha(base_test) == sha(head_test) == sha(harness)
receipt = {
    "schema_version": 1,
    "sources": {"before": {"repository": "max1874/ferry", "sha": BASE, "role": "exact upstream Before"},
                "after": {"repository": "Xalalau/ferry", "sha": head_sha, "role": "Android candidate After"}},
    "run": {"id": int(os.environ["GITHUB_RUN_ID"]), "url": f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}",
            "workflow_sha": os.environ["GITHUB_SHA"], "attempt": int(os.environ["GITHUB_RUN_ATTEMPT"])},
    "renderer": "Robolectric 4.18.1 / Android SDK 36 / Native Graphics / production Compose FerryApp",
    "viewport_dp": {"width": 360, "height": 1000, "density": "mdpi"},
    "content": "Synthetic messages, device, tag, query and connection; no live account data",
    "input": "Real Compose secondary mouse input and touch hold through production messageContext; UI navigation uses semantics actions",
    "physical_device_acceptance": False,
    "baseline_overlay": "Only ResultMessageActionsUiTest.kt added to src/test; no production adapter or source edits",
    "candidate_overlay": "None; tests come from the exact candidate commit",
    "fixture_sha256": sha(harness),
    "before_product": base_before,
    "after_product": head_before,
    "expected_captures": {"before": 16, "after": 32, "paired": 16, "after_only": 16},
    "expected_fixture_methods": 9,
    "build_variant": "Debug",
    "release_signing_used": False,
}
(EVIDENCE / "source-inputs.json").write_text(json.dumps(receipt, indent=2) + "\n")
print(json.dumps({"sources": receipt["sources"], "run": receipt["run"], "fixture_sha256": receipt["fixture_sha256"]}, indent=2))
