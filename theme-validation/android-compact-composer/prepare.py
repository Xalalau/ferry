"""Pin product checkouts; add the same capture-only fixture to their src/test directories."""
import hashlib
import json
import os
import re
import shutil
from pathlib import Path

BASE = "ce377d0795f7665b83c8f5d5a668a06484d04855"
OUT = Path(os.environ["RUNNER_TEMP"]) / "ferry-android-compact-composer-evidence"
OUT.mkdir(parents=True, exist_ok=True)

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def product_files(root):
    files = list((root / "android/app/src/main").rglob("*")) + list((root / "android/gradle").rglob("*"))
    files += [root / name for name in ("android/app/build.gradle.kts", "android/build.gradle.kts",
               "android/settings.gradle.kts", "android/gradle.properties", "android/gradlew")]
    return {str(path.relative_to(root)): sha(path) for path in sorted(files) if path.is_file()}

head_sha = os.environ["HEAD_SHA"]
assert re.fullmatch(r"[0-9a-f]{40}", head_sha)
assert os.environ["ACTUAL_HEAD"] == head_sha, "Candidate checkout mismatch"
assert os.environ["ACTUAL_BASE"] == BASE, "Upstream checkout mismatch"
assert os.environ["ACTUAL_REVIEW"] == os.environ["GITHUB_SHA"], "Workflow checkout mismatch"
fixture = Path("review/theme-validation/android-compact-composer/CompactComposerCaptureTest.kt")
package = Path("android/app/src/test/java/com/max1874/ferry")
originals = {}
for phase, checkout in (("before", Path("base")), ("after", Path("head"))):
    originals[phase] = product_files(checkout)
    target = checkout / package / fixture.name
    assert not target.exists(), "External fixture must not already exist in production checkout"
    shutil.copy2(fixture, target)
    assert sha(target) == sha(fixture)
    assert product_files(checkout) == originals[phase]

receipt = {
    "schema_version": 1,
    "sources": {"before": {"repository": "max1874/ferry", "sha": BASE, "role": "exact upstream main Before"},
                "after": {"repository": "Xalalau/ferry", "sha": head_sha, "role": "Android candidate After"}},
    "run": {"id": int(os.environ["GITHUB_RUN_ID"]),
            "url": f"https://github.com/{os.environ['GITHUB_REPOSITORY']}/actions/runs/{os.environ['GITHUB_RUN_ID']}",
            "workflow_sha": os.environ["GITHUB_SHA"], "attempt": int(os.environ["GITHUB_RUN_ATTEMPT"])},
    "renderer": "Robolectric 4.18.1 / Android SDK 36 / Native Graphics / production Compose Composer with native EditText",
    "window_dp": {"width": 1000, "height": 1400, "density": "mdpi"},
    "content": "Synthetic local draft and connected-state fixture; no user or account data",
    "input": "Native EditText focus, text and selection commands, with real Compose measurement",
    "physical_device_acceptance": False,
    "baseline_overlay": "Only identical CompactComposerCaptureTest.kt added to src/test; production unchanged",
    "candidate_overlay": "Only identical CompactComposerCaptureTest.kt added to src/test; production unchanged",
    "fixture_sha256": sha(fixture),
    "before_product": originals["before"], "after_product": originals["after"],
    "expected_captures": {"before": 14, "after": 14, "paired": 14, "after_only": 0},
    "expected_fixture_methods": 3,
    "build_variant": "Debug", "release_signing_used": False,
}
(OUT / "source-inputs.json").write_text(json.dumps(receipt, indent=2) + "\n")
print(json.dumps({"sources": receipt["sources"], "run": receipt["run"], "fixture_sha256": receipt["fixture_sha256"]}, indent=2))
