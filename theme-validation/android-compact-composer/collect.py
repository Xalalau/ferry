"""Preserve original PNG bytes and derive validation claims from actual XML and step outcomes."""
import collections
import hashlib
import json
import os
import shutil
import struct
import xml.etree.ElementTree as ET
from pathlib import Path

out = Path(os.environ["RUNNER_TEMP"]) / "ferry-android-compact-composer-evidence"
out.mkdir(parents=True, exist_ok=True)
errors = []
inputs = json.loads((out / "source-inputs.json").read_text()) if (out / "source-inputs.json").is_file() else {}
if not inputs:
    errors.append("Missing verified source inputs")

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def product_files(root):
    files = list((root / "android/app/src/main").rglob("*")) + list((root / "android/gradle").rglob("*"))
    files += [root / name for name in ("android/app/build.gradle.kts", "android/build.gradle.kts", "android/settings.gradle.kts", "android/gradle.properties", "android/gradlew")]
    return {str(path.relative_to(root)): sha(path) for path in sorted(files) if path.is_file()}

checks = {}
for label, checkout in (("before", "base"), ("after", "head")):
    checks[label + "_product_unchanged"] = product_files(Path(checkout)) == inputs.get(label + "_product")
    if not checks[label + "_product_unchanged"]:
        errors.append(label + ": production sources changed or source receipt missing")

def tests(checkout):
    totals = dict(tests=0, failures=0, errors=0, skipped=0, suites=0)
    suites, issues = [], []
    for path in sorted(Path(checkout, "android/app/build/test-results/testDebugUnitTest").glob("TEST-*.xml")):
        suite = ET.parse(path).getroot()
        row = {"name": suite.get("name"), "xml_sha256": sha(path)}
        for key in ("tests", "failures", "errors", "skipped"):
            row[key] = int(suite.get(key, 0)); totals[key] += row[key]
        totals["suites"] += 1
        suites.append(row)
        for case in suite.findall("testcase"):
            for kind in ("failure", "error", "skipped"):
                for issue in case.findall(kind):
                    issues.append({"suite": row["name"], "method": case.get("name"), "kind": kind,
                                   "message": issue.get("message", ""), "detail": (issue.text or "")[:16000]})
    if totals["tests"] == 0 or any(totals[key] for key in ("failures", "errors", "skipped")):
        errors.append(checkout + ": missing, failed or skipped tests")
    fixture = next((row for row in suites if row["name"] == "com.max1874.ferry.CompactComposerCaptureTest"), None)
    if not fixture or fixture["tests"] != inputs.get("expected_fixture_methods"):
        errors.append(checkout + ": compact composer fixture did not execute all expected methods")
    return {"totals": totals, "suites": suites, "issues": issues}

before_tests, after_tests = tests("base"), tests("head")
scenes = ("narrow-idle", "narrow-focused", "narrow-draft-focused", "narrow-draft-blurred", "narrow-draft-refocused", "wide-idle", "wide-focused")
themes = ("light", "dark")
images = []
for phase, checkout in (("before", "base"), ("after", "head")):
    source = Path("/tmp/ferry-compact-composer-" + checkout)
    target = out / phase
    target.mkdir(exist_ok=True)
    expected = {f"android-compact-composer-{scene}-{theme}.png": (scene, theme) for scene in scenes for theme in themes}
    found = {path.name for path in source.glob("android-compact-composer-*.png")}
    if found != set(expected):
        errors.append(f"{phase}: missing {sorted(set(expected)-found)}; unexpected {sorted(found-set(expected))}")
    for name in sorted(found & set(expected)):
        original = source / name
        data = original.read_bytes()
        if data[:8] != bytes([137,80,78,71,13,10,26,10]) or data[12:16] != b"IHDR":
            errors.append(phase + ": invalid PNG " + name); continue
        width, height = struct.unpack(">II", data[16:24])
        if width <= 0 or height <= 0:
            errors.append(phase + ": empty PNG " + name)
        frame_source = source / name.replace(".png", "-frame.json")
        if not frame_source.is_file():
            errors.append(phase + ": missing frame receipt " + name); continue
        frame = json.loads(frame_source.read_text())
        scene, theme = expected[name]
        if frame["scene"] != scene or frame["theme"] != theme or frame["png_sha256"] != sha(original):
            errors.append(phase + ": frame metadata/hash mismatch " + name)
        destination = target / name
        frame_target = target / frame_source.name
        shutil.copy2(original, destination)
        shutil.copy2(frame_source, frame_target)
        assert sha(original) == sha(destination) and sha(frame_source) == sha(frame_target)
        images.append({"path": str(destination.relative_to(out)), "phase": phase,
                       "scene": scene, "theme": theme, "pairing_id": f"android-{scene}-{theme}",
                       "source_sha": inputs.get("sources", {}).get(phase, {}).get("sha"),
                       "run_id": inputs.get("run", {}).get("id"), "renderer": inputs.get("renderer"),
                       "composer_width_dp": frame["composer_width_dp"], "width": width, "height": height,
                       "bytes": len(data), "sha256": sha(destination),
                       "frame_receipt": str(frame_target.relative_to(out)), "frame_receipt_sha256": sha(frame_target),
                       "framing": "Unedited capture of the production Composer subtree with native EditText"})

lint_path = Path("head/android/app/build/reports/lint-results-debug.xml")
lint = {"available": lint_path.is_file(), "counts": {}, "issues": []}
if lint_path.is_file():
    shutil.copy2(lint_path, out / "lint-results-debug.xml")
    lint["xml_sha256"] = sha(lint_path)
    for issue in ET.parse(lint_path).getroot().findall("issue"):
        lint["issues"].append({"id": issue.get("id"), "severity": issue.get("severity"), "message": issue.get("message")})
    lint["counts"] = dict(collections.Counter(issue["severity"] for issue in lint["issues"]))
if not lint["available"] or any(lint["counts"].get(level, 0) for level in ("Error", "Fatal")):
    errors.append("Candidate lint missing or contains errors")
for label in ("BASE", "HEAD"):
    if os.environ.get(label + "_OUTCOME") != "success":
        errors.append(label.lower() + " Gradle step did not succeed: " + os.environ.get(label + "_OUTCOME", "missing"))
log = (out / "head-gradle.log").read_text() if (out / "head-gradle.log").exists() else ""
for task in (":app:testDebugUnitTest", ":app:lintDebug", ":app:assembleDebug"):
    checks[task] = task in log and os.environ.get("HEAD_OUTCOME") == "success"
    if not checks[task]:
        errors.append("Missing successful candidate task: " + task)
counts = dict(collections.Counter(image["phase"] for image in images))
before_pairs = {image["pairing_id"] for image in images if image["phase"] == "before"}
after_pairs = {image["pairing_id"] for image in images if image["phase"] == "after"}
coverage = {"before": counts.get("before", 0), "after": counts.get("after", 0), "paired": len(before_pairs & after_pairs),
            "before_only": len(before_pairs-after_pairs), "after_only": len(after_pairs-before_pairs)}
manifest = {"schema_version": 1, "sources": inputs.get("sources"), "run": inputs.get("run"), "coverage": coverage, "images": images}
(out / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
validation = {"schema_version": 1, "result": "passed" if not errors else "failed", "run": inputs.get("run"),
              "sources": inputs.get("sources"), "renderer": inputs.get("renderer"), "physical_device_acceptance": False,
              "visual_review": "pending human/agent inspection of original PNGs", "checks": checks, "coverage": coverage,
              "before": {"step_outcome": os.environ.get("BASE_OUTCOME"), "tests": before_tests},
              "after": {"step_outcome": os.environ.get("HEAD_OUTCOME"), "tests": after_tests, "lint": lint},
              "source_inputs_sha256": sha(out / "source-inputs.json") if inputs else None,
              "manifest_sha256": sha(out / "manifest.json"), "errors": errors}
(out / "validation.json").write_text(json.dumps(validation, indent=2) + "\n")
files = sorted(path for path in out.rglob("*") if path.is_file() and path.name != "SHA256SUMS")
(out / "SHA256SUMS").write_text("".join(f"{sha(path)}  {path.relative_to(out)}\n" for path in files))
print(json.dumps({"result": validation["result"], "coverage": coverage, "before_tests": before_tests["totals"], "after_tests": after_tests["totals"], "lint": lint["counts"], "errors": errors}, indent=2))
if errors:
    raise SystemExit(1)
