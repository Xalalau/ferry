#!/usr/bin/env python3
"""Isolated CI evidence collector; never edits the checked-out product source."""

import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time

EVIDENCE = Path(os.environ["FERRY_EVIDENCE"])
CHECKS = EVIDENCE / "checks.json"
MANIFEST = EVIDENCE / "manifest.json"
REQUIRED = (
    "playwright-install", "chromium-install", "toolchains", "repository-policy",
    "theme-palette", "web-syntax", "go-race", "go-vet", "ferry-build", "web-tests",
)


def now():
    return datetime.datetime.now(datetime.timezone.utc).isoformat()


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(value, indent=2) + "\n")
    temporary.replace(path)


def read_json(path, fallback):
    return json.loads(path.read_text()) if path.is_file() else fallback


def digest(path):
    result = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(262144), b""):
            result.update(block)
    return result.hexdigest()


def record(entry):
    checks = read_json(CHECKS, [])
    checks = [old for old in checks if old["name"] != entry["name"]]
    checks.append(entry)
    write_json(CHECKS, checks)


def check(name, command):
    if not re.fullmatch(r"[a-z0-9-]+", name):
        raise ValueError("Invalid evidence check name")
    entry = {
        "name": name, "command": command, "working_directory": str(Path.cwd()),
        "started_at": now(), "status": "running", "log": name + ".log",
    }
    record(entry)
    started = time.monotonic()
    print("::group::" + name, flush=True)
    code = 1
    with (EVIDENCE / entry["log"]).open("w") as log:
        heading = "$ " + " ".join(command) + "\n"
        print(heading, end="", flush=True)
        log.write(heading)
        try:
            with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                  text=True, errors="replace", bufsize=1) as process:
                for line in process.stdout:
                    print(line, end="", flush=True)
                    log.write(line)
                    log.flush()
                code = process.wait()
        except OSError as error:
            message = str(error) + "\n"
            print(message, end="", flush=True)
            log.write(message)
            code = 127
    entry.update(
        finished_at=now(), duration_seconds=round(time.monotonic() - started, 3),
        exit_code=code, status="passed" if code == 0 else "failed",
    )
    record(entry)
    print("::endgroup::", flush=True)
    return code


def skip(name, reason):
    record({"name": name, "status": "skipped", "reason": reason, "recorded_at": now()})


def prepare():
    requested = os.environ["FERRY_SOURCE_SHA"]
    actual = os.environ["FERRY_ACTUAL_SOURCE_SHA"]
    helper = os.environ["FERRY_HELPER_SHA"]
    manifest = {
        "kind": "Ferry exact-source Server and Web validation",
        "created_at": now(),
        "source_repository": "Xalalau/ferry",
        "requested_source_sha": requested,
        "actual_source_sha": actual,
        "source_matches_request": requested == actual and bool(re.fullmatch(r"[0-9a-f]{40}", requested)),
        "upstream_comparison_base": os.environ["FERRY_UPSTREAM_BASE"],
        "helper_sha": helper,
        "workflow_sha": os.environ["FERRY_WORKFLOW_SHA"],
        "workflow_ref": os.environ["FERRY_WORKFLOW_REF"],
        "run_url": os.environ["GITHUB_SERVER_URL"] + "/" + os.environ["GITHUB_REPOSITORY"] +
                   "/actions/runs/" + os.environ["GITHUB_RUN_ID"],
        "run_attempt": os.environ["GITHUB_RUN_ATTEMPT"],
        "runner_image": {"os": os.environ.get("ImageOS"), "version": os.environ.get("ImageVersion")},
        "requested_toolchains": {"go": "1.26.3", "node_major": 24, "playwright": "1.65.2", "browser": "Chromium"},
        "source_inputs": {name: digest(Path(name)) for name in ("go.mod", "go.sum")},
        "scope": "Repository and palette policy; full Go race tests and vet; built Ferry; all Web test files, sequential.",
        "excluded": ["Native platform tests", "Docker build or push", "Deployment", "Release publication"],
    }
    write_json(MANIFEST, manifest)
    write_json(CHECKS, [])
    print(json.dumps(manifest, indent=2), flush=True)
    return 0 if manifest["source_matches_request"] else 1


def toolchains():
    commands = {
        "go": ["go", "env", "GOVERSION"],
        "node": ["node", "--version"],
        "playwright": ["node", "-p", "require('playwright/package.json').version"],
        "chromium": ["node", "-e", "const { chromium } = require('playwright'); (async () => { const browser = await chromium.launch({ headless: true }); try { console.log(browser.version()); } finally { await browser.close(); } })().catch(error => { console.error(error); process.exitCode = 1; });"],
    }
    observed = {}
    for name, command in commands.items():
        observed[name] = subprocess.check_output(command, text=True).strip()
        print(name + ": " + observed[name], flush=True)
    manifest = read_json(MANIFEST, {})
    manifest["observed_toolchains"] = observed
    write_json(MANIFEST, manifest)
    return 0 if (observed["go"] == "go1.26.3" and
                 observed["node"].startswith("v24.") and observed["playwright"] == "1.65.2") else 1


def run():
    manifest = read_json(MANIFEST, {})
    if not manifest.get("source_matches_request"):
        raise ValueError("Exact product source was not verified")
    failed = check("toolchains", [sys.executable, str(Path(__file__).resolve()), "toolchains"]) != 0
    if failed:
        return 1
    commands = [
        ("repository-policy", ["sh", "scripts/check-repo.sh"]),
        ("theme-palette", ["node", "scripts/check-theme-palette.cjs"]),
        ("web-syntax", ["node", "--check", "internal/webui/assets/app.js"]),
        ("go-race", ["go", "test", "-race", "-count=1", "./..."]),
        ("go-vet", ["go", "vet", "./..."]),
        ("ferry-build", ["go", "build", "-o", os.environ["FERRY_BIN"], "./cmd/ferry"]),
    ]
    built = False
    for name, command in commands:
        success = check(name, command) == 0
        failed = failed or not success
        if name == "ferry-build":
            built = success
    # The broader *test.cjs glob also includes confirmation-test and local-lock-test,
    # matching the repository's own ci.yml rather than silently omitting them.
    tests = sorted(str(path) for path in Path("internal/webui").glob("*test.cjs"))
    tests += sorted(str(path) for path in Path("scripts").glob("*.test.cjs"))
    manifest = read_json(MANIFEST, {})
    manifest["web_test_files"] = tests
    write_json(MANIFEST, manifest)
    if built and tests:
        failed = check("web-tests", ["node", "--test", "--test-concurrency=1", *tests]) != 0 or failed
    else:
        skip("web-tests", "Ferry binary did not build or no Web test files were found.")
        failed = True
    return 1 if failed else 0


def finalize():
    manifest = read_json(MANIFEST, {})
    if not manifest:
        raise ValueError("The source manifest was not created")
    checks = read_json(CHECKS, [])
    for entry in checks:
        if entry["status"] == "running":
            entry.update(status="interrupted", recorded_at=now())
    present = {entry["name"] for entry in checks}
    for name in REQUIRED:
        if name not in present:
            checks.append({"name": name, "status": "not_run", "recorded_at": now()})
    write_json(CHECKS, checks)
    results = {entry["name"]: entry["status"] for entry in checks}
    manifest["finished_at"] = now()
    manifest["checks"] = results
    manifest["step_outcomes"] = {key: os.environ.get("FERRY_" + key.upper() + "_STEP_OUTCOME")
                                 for key in ("check", "browser", "go", "node")}
    manifest["all_required_checks_passed"] = manifest.get("source_matches_request", False) and all(
        results.get(name) == "passed" for name in REQUIRED)
    binary = Path(os.environ["FERRY_BIN"])
    if binary.is_file():
        manifest["ferry_binary"] = {"bytes": binary.stat().st_size, "sha256": digest(binary)}
    write_json(MANIFEST, manifest)
    sums = "".join(digest(path) + "  " + path.name + "\n"
                   for path in sorted(EVIDENCE.iterdir()) if path.is_file() and path.name != "SHA256SUMS")
    (EVIDENCE / "SHA256SUMS").write_text(sums)
    # CI logs remain a second copy of the small manifest/results if artifact transport fails.
    print(json.dumps(manifest, indent=2), flush=True)
    print(json.dumps(checks, indent=2), flush=True)
    print(sums, end="", flush=True)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with Path(summary).open("a") as stream:
            stream.write("## Exact-source Server and Web validation\n\n")
            stream.write("Source: `" + manifest["actual_source_sha"] + "`\n\n")
            stream.write("Helper: `" + manifest["helper_sha"] + "`\n\n")
            stream.write("| Check | Result |\n| --- | --- |\n")
            for entry in checks:
                stream.write("| " + entry["name"] + " | " + entry["status"] + " |\n")
    return 0 if manifest["all_required_checks_passed"] else 1


if __name__ == "__main__":
    command = sys.argv[1]
    if command == "check":
        sys.exit(check(sys.argv[2], sys.argv[3:]))
    sys.exit({"prepare": prepare, "toolchains": toolchains, "run": run, "finalize": finalize}[command]())
