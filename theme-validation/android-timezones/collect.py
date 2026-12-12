import hashlib
import json
import os
from pathlib import Path
import shutil
import xml.etree.ElementTree as ET

out = Path(os.environ["RUNNER_TEMP"]) / "ferry-android-timezone-evidence"
out.mkdir(parents=True, exist_ok=True)
expected_pairs = ["android-timezone-comparison-" + scene + "-" + theme + ".png"
                  for scene in ("settings", "timeline") for theme in ("light", "dark")]
expected_demo = ["android-timezone-" + scene + "-" + theme + ".png"
                 for scene in ("server", "device", "picker", "timeline-utc", "timeline-new-york") for theme in ("light", "dark")]
records = {}
for role in ("base", "head"):
    source = Path("/tmp/ferry-timezones-" + role)
    compare = out / ("before-upstream" if role == "base" else "after-comparison")
    compare.mkdir(exist_ok=True)
    images = []
    for name in expected_pairs:
        path = source / name
        if path.is_file():
            target = compare / name
            shutil.copy2(path, target)
            images.append(dict(path=str(target.relative_to(out)), sha256=hashlib.sha256(target.read_bytes()).hexdigest(), bytes=target.stat().st_size))
    reports = out / (role + "-reports")
    reports.mkdir(exist_ok=True)
    totals = dict(tests=0, failures=0, errors=0, skipped=0)
    for path in Path(role + "/android/app/build/test-results/testDebugUnitTest").glob("TEST-*.xml"):
        shutil.copy2(path, reports / path.name)
        suite = ET.parse(path).getroot()
        for key in totals: totals[key] += int(suite.get(key, 0))
    for name in ("lint-results-debug.xml", "lint-results-debug.html"):
        path = Path(role + "/android/app/build/reports/" + name)
        if path.exists(): shutil.copy2(path, reports / name)
    records[role] = dict(outcome=os.environ.get(role.upper()+"_OUTCOME"), tests=totals, comparison_images=images)
demo = out / "after-demonstrations"
demo.mkdir(exist_ok=True)
demonstrations = []
for name in expected_demo:
    path = Path("/tmp/ferry-timezones-head") / name
    if path.is_file():
        shutil.copy2(path, demo / name)
        demonstrations.append(dict(path=str((demo/name).relative_to(out)), sha256=hashlib.sha256(path.read_bytes()).hexdigest(), bytes=path.stat().st_size))
records["demonstrations"] = demonstrations
records["comparison_pairs"] = [dict(before="before-upstream/"+name, after="after-comparison/"+name) for name in expected_pairs]
records["complete"] = (
    all(records[role]["outcome"] == "success" and records[role]["tests"]["tests"] > 0
        and all(records[role]["tests"][key] == 0 for key in ("failures", "errors", "skipped"))
        and len(records[role]["comparison_images"]) == len(expected_pairs) for role in ("base", "head"))
    and len(demonstrations) == len(expected_demo)
)
(out / "validation-receipt.json").write_text(json.dumps(records, indent=2)+"\n")
print(json.dumps(records, indent=2))
assert records["complete"], "Compilation, tests, lint/build or required original screenshots are incomplete; inspect receipts and logs."
