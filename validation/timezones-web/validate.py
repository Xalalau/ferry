#!/usr/bin/env python3
"""Isolated CI evidence collector; never edits the checked-out product source."""

import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time

EVIDENCE = Path(os.environ["FERRY_EVIDENCE"])
CHECKS = EVIDENCE / "checks.json"
MANIFEST = EVIDENCE / "manifest.json"
FULL_REQUIRED = (
    "playwright-install", "chromium-install", "media-encoder-install", "toolchains", "repository-policy",
    "theme-palette", "web-syntax", "go-race", "go-vet", "ferry-build", "web-tests", "media-coverage",
)

TRUSTED_GO_HELPER = "5bc4ff2575877cd61c125c99de242c849817fd42"


def mode():
    value = os.environ.get("FERRY_VALIDATION_MODE", "full")
    if value not in ("full", "web"):
        raise ValueError("Unknown validation mode")
    return value


def required_checks():
    return FULL_REQUIRED if mode() == "full" else tuple(
        name for name in FULL_REQUIRED if name not in ("go-race", "go-vet")) + ("go-receipt",)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def web_test(path):
    return bool(re.fullmatch(r"(?:internal/webui/[^/]*test|scripts/[^/]*\.test)\.cjs", path))


def tracked_sources(directory):
    # Sandboxd validation uses the owner's wrapper; Actions uses its isolated checkout.
    wrapper = os.environ.get("FERRY_GIT_WRAPPER")
    git = [wrapper, "macaco"] if wrapper else ["git"]
    names = subprocess.check_output([*git, "ls-files", "-z"], cwd=directory).decode().split("\0")
    entries = {}
    for name in filter(None, names):
        path = directory / name
        if path.is_symlink():
            data = os.readlink(path).encode()
            entries[name] = {"mode": "symlink", "sha256": hashlib.sha256(data).hexdigest()}
        else:
            require(path.is_file(), "Tracked source is missing: " + name)
            entries[name] = {"mode": "executable" if path.stat().st_mode & 0o111 else "file",
                             "sha256": digest(path)}
    return entries


def tree_digest(entries):
    return hashlib.sha256(json.dumps(entries, sort_keys=True, separators=(",", ":")).encode()).hexdigest()


def verify_go_receipt():
    receipt = Path(os.environ["FERRY_GO_RECEIPT_DIRECTORY"])
    baseline = Path(os.environ["FERRY_GO_BASELINE_DIRECTORY"])
    expected_sha = os.environ["FERRY_GO_SOURCE_SHA"]
    run_id = os.environ["FERRY_GO_RECEIPT_RUN"]
    attempt = os.environ["FERRY_GO_RECEIPT_ATTEMPT"]
    require(os.environ["FERRY_ACTUAL_GO_SOURCE_SHA"] == expected_sha, "Go baseline checkout SHA differs")
    checked = set()
    for line in (receipt / "SHA256SUMS").read_text().splitlines():
        checksum, name = line.split("  ", 1)
        relative = Path(name)
        require(not relative.is_absolute() and ".." not in relative.parts, "Unsafe receipt checksum path")
        path = receipt / relative
        require(name not in checked and path.is_file() and not path.is_symlink(), "Invalid receipt file")
        require(re.fullmatch(r"[0-9a-f]{64}", checksum) and digest(path) == checksum, "Receipt checksum differs: " + name)
        checked.add(name)
    require({"manifest.json", "checks.json", "go-race.log", "go-vet.log"} <= checked, "Incomplete Go receipt")
    prior = read_json(receipt / "manifest.json", {})
    checks = read_json(receipt / "checks.json", [])
    expected_url = "https://github.com/Xalalau/ferry/actions/runs/" + run_id
    require(prior.get("run_url") == expected_url and prior.get("run_attempt") == attempt, "Go receipt run differs")
    require(prior.get("helper_sha") == TRUSTED_GO_HELPER, "Go receipt helper is not the reviewed full-check implementation")
    require(prior.get("source_repository") == "Xalalau/ferry" and prior.get("source_matches_request") is True and
            prior.get("actual_source_sha") == expected_sha and prior.get("requested_source_sha") == expected_sha,
            "Go receipt source differs")
    require(prior.get("observed_toolchains", {}).get("go") == "go1.26.3", "Go receipt used a different toolchain")
    by_name = {entry["name"]: entry for entry in checks}
    require(len(by_name) == len(checks), "Duplicate receipt checks")
    commands = {"go-race": ["go", "test", "-race", "-count=1", "./..."], "go-vet": ["go", "vet", "./..."]}
    for name, command in commands.items():
        check = by_name.get(name, {})
        require(check.get("status") == "passed" and check.get("exit_code") == 0 and check.get("command") == command and
                prior.get("checks", {}).get(name) == "passed", "Go receipt does not prove " + name)
    before = tracked_sources(baseline)
    after = tracked_sources(Path.cwd())
    changed = [{"path": name, "before": before.get(name), "after": after.get(name)}
               for name in sorted(before.keys() | after.keys()) if before.get(name) != after.get(name)]
    require(all(web_test(entry["path"]) for entry in changed),
            "Source changed outside Web tests: " + ", ".join(entry["path"] for entry in changed if not web_test(entry["path"])))
    production_before = {name: value for name, value in before.items() if not web_test(name)}
    production_after = {name: value for name, value in after.items() if not web_test(name)}
    require(production_before == production_after, "Product source differs from the completed Go validation")
    go_before = {name: value for name, value in before.items() if name.endswith(".go") or name in ("go.mod", "go.sum")}
    go_after = {name: value for name, value in after.items() if name.endswith(".go") or name in ("go.mod", "go.sum")}
    require(go_before == go_after, "Go source or dependency inputs differ")
    proof = {
        "receipt_run_url": expected_url, "receipt_source_sha": expected_sha,
        "receipt_helper_sha": prior["helper_sha"], "candidate_source_sha": os.environ["FERRY_SOURCE_SHA"],
        "receipt_manifest_sha256": digest(receipt / "manifest.json"),
        "receipt_checksums_verified": len(checked),
        "download_action_digest_mismatch_policy": "error",
        "allowed_differences": "Only internal/webui/*test.cjs and scripts/*.test.cjs",
        "changed_files": changed,
        "same_product_source": True, "product_files": len(production_after),
        "baseline_product_sha256": tree_digest(production_before), "candidate_product_sha256": tree_digest(production_after),
        "same_go_inputs": True, "go_input_files": len(go_after),
        "baseline_go_sha256": tree_digest(go_before), "candidate_go_sha256": tree_digest(go_after),
    }
    write_json(EVIDENCE / "go-baseline-files.json", before)
    write_json(EVIDENCE / "candidate-files.json", after)
    write_json(EVIDENCE / "go-reuse-proof.json", proof)
    shutil.copytree(receipt, EVIDENCE / "go-receipt", dirs_exist_ok=True)
    for name in commands:
        record({"name": name, "status": "reused", "executed_in_this_run": False,
                "receipt_run_url": expected_url, "receipt_source_sha": expected_sha,
                "receipt_check": by_name[name]})
    manifest = read_json(MANIFEST, {})
    manifest["go_reuse"] = proof
    write_json(MANIFEST, manifest)
    print(json.dumps(proof, indent=2), flush=True)
    return 0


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
        "validation_mode": mode(),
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
        "scope": "Repository and palette policy; built Ferry; all Web test files, sequential; " +
                 ("full Go race tests and vet." if mode() == "full" else "prior Go receipts accepted only after product-source equality proof."),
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
        "ffmpeg": ["ffmpeg", "-version"],
        "chromium": ["node", "-e", "const { chromium } = require('playwright'); (async () => { const browser = await chromium.launch({ headless: true }); try { console.log(browser.version()); } finally { await browser.close(); } })().catch(error => { console.error(error); process.exitCode = 1; });"],
    }
    observed = {}
    for name, command in commands.items():
        observed[name] = subprocess.check_output(command, text=True).strip()
        if name == "ffmpeg": observed[name] = observed[name].splitlines()[0]
        print(name + ": " + observed[name], flush=True)
    manifest = read_json(MANIFEST, {})
    encoders = subprocess.check_output(["ffmpeg", "-hide_banner", "-encoders"], text=True)
    required_encoders = ("aac", "libmp3lame", "flac", "libopus")
    require(all(" " + codec + " " in encoders for codec in required_encoders), "A required audio fixture encoder is missing")
    manifest["observed_audio_encoders"] = list(required_encoders)
    manifest["observed_toolchains"] = observed
    write_json(MANIFEST, manifest)
    return 0 if (observed["go"] == "go1.26.3" and
                 observed["node"].startswith("v24.") and observed["playwright"] == "1.65.2") else 1


def media_coverage():
    log = (EVIDENCE / "web-tests.log").read_text(errors="replace")
    log = re.sub(r"\x1b\[[0-9;]*m", "", log)
    summary = {name: int(value) for name, value in re.findall(
        r"^ℹ (tests|pass|fail|cancelled|skipped|todo) (\d+)$", log, re.MULTILINE)}
    formats = ("m4a", "mp3", "flac", "ogg", "weba", "aac")
    completed = {}
    for ext in formats:
        match = re.search(r"^.*Harbor recording\." + ext +
                          r" HTTP (?:200|206); clock \(s\): .+original \d+ bytes saved$", log, re.MULTILINE)
        if match:
            completed[ext] = match.group(0)
    receipt = {"required_compressed_audio_formats": list(formats), "completed_playback_and_original_download": completed,
               "node_summary": summary}
    write_json(EVIDENCE / "media-coverage.json", receipt)
    manifest = read_json(MANIFEST, {})
    manifest["web_test_summary"] = summary
    manifest["media_coverage"] = receipt
    write_json(MANIFEST, manifest)
    print(json.dumps(receipt, indent=2), flush=True)
    require(set(completed) == set(formats), "Compressed audio coverage was not completed for every required format")
    require(summary.get("skipped") == 0, "Web tests skipped cases; inspect the retained test log")
    return 0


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
    ]
    if mode() == "full":
        commands += [
            ("go-race", ["go", "test", "-race", "-count=1", "./..."]),
            ("go-vet", ["go", "vet", "./..."]),
        ]
    else:
        prior_checks = {entry["name"]: entry["status"] for entry in read_json(CHECKS, [])}
        require(prior_checks.get("go-receipt") == "passed" and all(
            prior_checks.get(name) == "reused" for name in ("go-race", "go-vet")),
            "Web mode requires verified Go receipts and unchanged product source")
    commands.append(("ferry-build", ["go", "build", "-o", os.environ["FERRY_BIN"], "./cmd/ferry"]))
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
        failed = check("media-coverage", [sys.executable, str(Path(__file__).resolve()), "media-coverage"]) != 0 or failed
    else:
        skip("web-tests", "Ferry binary did not build or no Web test files were found.")
        skip("media-coverage", "Web tests did not run.")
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
    for name in required_checks():
        if name not in present:
            checks.append({"name": name, "status": "not_run", "recorded_at": now()})
    write_json(CHECKS, checks)
    results = {entry["name"]: entry["status"] for entry in checks}
    manifest["finished_at"] = now()
    manifest["checks"] = results
    manifest["step_outcomes"] = {key: os.environ.get("FERRY_" + key.upper() + "_STEP_OUTCOME")
                                 for key in ("check", "browser", "go", "node")}
    complete = manifest.get("source_matches_request", False) and all(
        results.get(name) == "passed" for name in required_checks())
    if mode() == "web":
        proof = manifest.get("go_reuse", {})
        current_product = {name: value for name, value in tracked_sources(Path.cwd()).items() if not web_test(name)}
        stable = bool(proof) and tree_digest(current_product) == proof.get("candidate_product_sha256")
        manifest["product_source_unchanged_during_run"] = stable
        complete = complete and stable and all(results.get(name) == "reused" for name in ("go-race", "go-vet"))
    manifest["all_required_checks_passed"] = complete and mode() == "full"
    manifest["validation_complete"] = complete
    manifest["checks_not_executed_here"] = ["go-race", "go-vet"] if mode() == "web" else []
    binary = Path(os.environ["FERRY_BIN"])
    if binary.is_file():
        manifest["ferry_binary"] = {"bytes": binary.stat().st_size, "sha256": digest(binary)}
    write_json(MANIFEST, manifest)
    sums = "".join(digest(path) + "  " + path.relative_to(EVIDENCE).as_posix() + "\n"
                   for path in sorted(EVIDENCE.rglob("*")) if path.is_file() and path != EVIDENCE / "SHA256SUMS")
    (EVIDENCE / "SHA256SUMS").write_text(sums)
    # CI logs remain a second copy of the small manifest/results if artifact transport fails.
    print(json.dumps(manifest, indent=2), flush=True)
    print(json.dumps(checks, indent=2), flush=True)
    print(sums, end="", flush=True)
    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with Path(summary).open("a") as stream:
            stream.write("## Exact-source " + mode() + " validation\n\n")
            stream.write("Source: `" + manifest["actual_source_sha"] + "`\n\n")
            stream.write("Helper: `" + manifest["helper_sha"] + "`\n\n")
            stream.write("| Check | Result |\n| --- | --- |\n")
            for entry in checks:
                status = "reused receipt; not executed here" if entry["status"] == "reused" else entry["status"]
                stream.write("| " + entry["name"] + " | " + status + " |\n")
    return 0 if manifest["validation_complete"] else 1


if __name__ == "__main__":
    command = sys.argv[1]
    if command == "check":
        sys.exit(check(sys.argv[2], sys.argv[3:]))
    sys.exit({"prepare": prepare, "verify-go-receipt": verify_go_receipt, "toolchains": toolchains, "media-coverage": media_coverage, "run": run, "finalize": finalize}[command]())
