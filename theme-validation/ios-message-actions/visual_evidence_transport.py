#!/usr/bin/env python3
"""Bounded, allowlisted recovery of native captures; standard library only.

The text stream belongs in the workflow log. Never return its payload through MCP.
A successful transport is not a new functional acceptance or device certification.
"""
from __future__ import annotations

import argparse
import base64
import binascii
import hashlib
import io
import json
import math
import os
from pathlib import Path, PurePosixPath
import re
import socket
import stat
import struct
import subprocess
import sys
import time
from urllib.parse import urlsplit
import zipfile
import zlib

ROLE = os.environ.get("FERRY_COMPARISON_ROLE", "before")
if ROLE not in ("before", "after"):
    raise ValueError("FERRY_COMPARISON_ROLE must be before or after.")
CONFIG = json.loads(Path(__file__).with_name("pins.json").read_text())
PINNED = {key: CONFIG[key] for key in ("before", "after")}
SOURCE = PINNED[ROLE]
VISUAL = PINNED["after"]
SOURCES = {ROLE: SOURCE}
ORIGINAL = {"reference_source": PINNED["before"], "boundary": "Unchanged upstream; no prior visual task evidence is reused."}
MAX_ARCHIVE = 24 * 1024 * 1024
MAX_EXPANDED = 80 * 1024 * 1024
CHUNK_BYTES = 2048
SCENES = tuple(context + "-" + state for context in ("favorites", "search", "tags", "types")
               for state in (("list", "menu", "selection") if ROLE == "after" else ("list",)))
EXTRA_SCENES = ("light-favorites-unfavorite-receipt", "light-search-query-retired",
                "light-tags-removal-receipt", "light-search-explicit-reply") if ROLE == "after" else ()
APP_PNG_NAMES = tuple(f"{ROLE}-{mode}-{surface}" for mode in ("light", "dark") for surface in SCENES) + tuple(f"{ROLE}-{scene}" for scene in EXTRA_SCENES)
TAG_PNG_NAMES = ()
DIAGNOSTIC_PNG_NAMES = tuple(f"{ROLE}-{mode}-diagnostic" for mode in (("light", "dark", "scope") if ROLE == "after" else ("light", "dark")))
DIAGNOSTIC_JSON_NAMES = tuple(name + "-state" for name in DIAGNOSTIC_PNG_NAMES)
PNG_NAMES = APP_PNG_NAMES + DIAGNOSTIC_PNG_NAMES
FRAME_NAMES = COMPOSER_NAMES = BRAND_NAMES = ()
SCENE_FRAME_NAMES = tuple(name + "-frame" for name in APP_PNG_NAMES)
COVERAGE_NAMES = tuple(f"{ROLE}-{mode}-scene-coverage" for mode in ("light", "dark"))
SCOPE_NAMES = (f"{ROLE}-scope-journey",) if ROLE == "after" else ()
ATTACHMENTS = {**{name: ".png" for name in PNG_NAMES},
               **{name: ".json" for name in SCENE_FRAME_NAMES + COVERAGE_NAMES + SCOPE_NAMES + DIAGNOSTIC_JSON_NAMES}}
GATES = {"results-ui-light": 1, "results-ui-dark": 1}
if ROLE == "after":
    GATES = {"candidate-unit": CONFIG["unit_methods"], **GATES, "results-ui-scope": 1}
ROOT_JSON = ("source-manifests.json", "source-integrity.json",
             *(f"{gate}.{suffix}.json" for gate in GATES for suffix in ("summary", "test-count")))
GENERATED = {"dns-initial.json", "dns-final.json", "selected-attachments.json",
             "capture-recovery.json", "file-manifest.json"}
ALLOWED = set(ROOT_JSON) | GENERATED | {
    f"attachments/{name}{suffix}" for name, suffix in ATTACHMENTS.items()
}
SUMMARY = {"result": "Passed", "totalTestCount": 1, "passedTests": 1,
           "failedTests": 0, "skippedTests": 0, "expectedFailures": 0}
PREFIX = "FERRY_RESULTS_V1_"
SHA = re.compile(r"[0-9a-f]{64}")
RUN = re.compile(r"https://github\.com/Xalalau/ferry/actions/runs/[0-9]+")


class Invalid(ValueError):
    pass


def require(condition: bool, message: str) -> None:
    if not condition:
        raise Invalid(message)


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def file_sha(path: Path) -> str:
    result = hashlib.sha256()
    with path.open("rb") as source:
        while part := source.read(262144):
            result.update(part)
    return result.hexdigest()


def jbytes(value: object) -> bytes:
    return (json.dumps(value, indent=2, sort_keys=True, allow_nan=False) + "\n").encode()


def strict_json(data: bytes | str) -> object:
    def invalid_constant(_value: str) -> None:
        raise Invalid("Non-finite JSON number.")
    return json.loads(data, parse_constant=invalid_constant)


def regular(path: Path, *, limit: int = MAX_EXPANDED) -> bytes:
    require(not path.is_symlink() and path.is_file(), "Expected a regular input file.")
    require(path.stat().st_size <= limit, "Input file exceeds its size bound.")
    return path.read_bytes()


def member(name: str) -> str:
    path = PurePosixPath(name)
    require(bool(name) and path.as_posix() == name and not path.is_absolute()
            and all(part not in ("", ".", "..") for part in path.parts)
            and "\\" not in name and ":" not in name and "\x00" not in name,
            "Non-canonical relative member name.")
    return name


def write_new(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("xb") as target:
        target.write(data)


def png_size(data: bytes) -> list[int]:
    require(data.startswith(b"\x89PNG\r\n\x1a\n"), "A selected image is not a PNG.")
    offset, dimensions, idat = 8, None, False
    while offset < len(data):
        require(offset + 12 <= len(data), "Truncated PNG chunk.")
        length = struct.unpack(">I", data[offset:offset + 4])[0]
        end = offset + 12 + length
        require(end <= len(data), "Truncated PNG payload.")
        kind = data[offset + 4:offset + 8]
        payload = data[offset + 8:end - 4]
        expected = struct.unpack(">I", data[end - 4:end])[0]
        require(zlib.crc32(kind + payload) & 0xffffffff == expected, "PNG CRC mismatch.")
        if dimensions is None:
            require(kind == b"IHDR" and length == 13, "PNG must begin with IHDR.")
            dimensions = list(struct.unpack(">II", payload[:8]))
            require(all(value > 0 for value in dimensions), "Invalid PNG dimensions.")
        if kind == b"IDAT":
            idat = True
        if kind == b"IEND":
            require(length == 0 and end == len(data) and idat, "Invalid PNG ending.")
            return dimensions
        offset = end
    raise Invalid("PNG has no complete IEND.")


def source_pins(data: bytes) -> dict:
    value = strict_json(data)
    rows = value["sources"]
    require(len(rows) == 1, "Unexpected source manifest cardinality.")
    return {row["label"]: row["commit"] for row in rows}


def passed_gate(summary: bytes, receipt: bytes, expected: int) -> bool:
    actual, count = strict_json(summary), strict_json(receipt)
    wanted = {**SUMMARY, "totalTestCount": expected, "passedTests": expected}
    return (all(actual.get(key) == value for key, value in wanted.items())
            and count.get("passed") is True and count.get("expected") == expected
            and count.get("xcode_exit") == 0 and count.get("observed") == wanted)


def passed_composer(receipt: bytes, png: bytes, name: str) -> bool:
    value = strict_json(receipt)
    shot = name.removesuffix("-composer-appearance")
    mode = "light" if "-light-" in name else "dark"
    size = png_size(png)
    wanted = {"dark_editor_upper_exclusive": 0.5, "light_editor_lower_exclusive": 0.6,
              "dark_send_lower_exclusive": 0.55, "light_send_upper_exclusive": 0.5}
    background = value.get("editor_background_median_brightness")
    action = value.get("send_fill_median_brightness")
    if not all(type(v) in (int, float) and math.isfinite(v) and 0 <= v <= 1 for v in (background, action)):
        return False
    for key in ("editor_sample_pixels", "send_sample_pixels"):
        rect = value.get(key)
        if (not isinstance(rect, list) or len(rect) != 4
                or not all(type(v) in (int, float) and math.isfinite(v) for v in rect)):
            return False
        x, y, width, height = rect
        if not (x >= 0 and y >= 0 and width > 0 and height > 0
                and x + width <= size[0] and y + height <= size[1]):
            return False
    editor_matches = background < 0.5 if mode == "dark" else background > 0.6
    send_matches = (action > 0.55 if mode == "dark" else action < 0.5) if ROLE == "after" else True
    matches = editor_matches and send_matches
    keyboard = "-composer-focused" in name
    return (matches and value.get("kind") == "native-composer-appearance"
            and value.get("appearance") == mode and value.get("screenshot_name") == shot
            and value.get("screenshot_pixels") == size and value.get("thresholds") == wanted
            and value.get("keyboard_present") is keyboard and value.get("expected_keyboard") is keyboard
            and value.get("refined_send_guard_applied") is (ROLE == "after")
            and value.get("passed") is True)


def dns(args: argparse.Namespace) -> int:
    started = time.monotonic()
    result = {"schema_version": 1, "kind": "actions-results-dns",
              "hostname": None, "status": "unset", "timeout_seconds": 10,
              "addresses": []}
    # Never serialize the source URL, userinfo, path, query, environment, or exception text.
    raw = os.environ.get("ACTIONS_RESULTS_URL", "")
    if raw:
        try:
            parsed = urlsplit(raw)
            host = parsed.hostname
            require(parsed.scheme in ("https", "http") and host is not None
                    and len(host) <= 253 and re.fullmatch(r"[A-Za-z0-9.-]+", host) is not None,
                    "Invalid results hostname.")
            result["hostname"] = host.lower()
            code = (
                "import json,socket,sys\n"
                "try:\n"
                " a=sorted({r[4][0] for r in socket.getaddrinfo(sys.argv[1],None,type=socket.SOCK_STREAM)})\n"
                " print(json.dumps({'status':'resolved','addresses':a[:16]}))\n"
                "except OSError as e:\n"
                " print(json.dumps({'status':'error','addresses':[],'error_code':e.errno}))\n"
            )
            completed = subprocess.run([sys.executable, "-c", code, host],
                                       capture_output=True, text=True, timeout=10,
                                       env={"PATH": os.environ.get("PATH", "")})
            if completed.returncode == 0:
                observed = strict_json(completed.stdout)
                result.update({key: observed[key] for key in ("status", "addresses")})
                if "error_code" in observed:
                    result["error_code"] = observed["error_code"]
            else:
                result["status"] = "resolver-process-error"
        except subprocess.TimeoutExpired:
            result["status"] = "timeout"
        except (ValueError, TypeError, OSError):
            result["status"] = "invalid"
    result["elapsed_seconds"] = round(time.monotonic() - started, 3)
    write_new(args.output, jbytes(result))
    print(json.dumps({"dns_status": result["status"], "hostname": result["hostname"]}))
    return 0


def sanitized_dns(path: Path) -> bytes:
    value = strict_json(regular(path, limit=65536))
    require(value.get("kind") == "actions-results-dns", "Unexpected DNS diagnostic schema.")
    host = value.get("hostname")
    require(host is None or (isinstance(host, str) and len(host) <= 253
                            and re.fullmatch(r"[A-Za-z0-9.-]+", host) is not None),
            "Invalid DNS diagnostic hostname.")
    statuses = {"unset", "resolved", "error", "resolver-process-error", "timeout", "invalid"}
    require(value.get("status") in statuses, "Unexpected DNS diagnostic status.")
    addresses = value.get("addresses", [])
    require(isinstance(addresses, list) and len(addresses) <= 16
            and all(isinstance(item, str) and re.fullmatch(r"[0-9a-fA-F:.%]+", item) for item in addresses),
            "Invalid DNS diagnostic addresses.")
    result = {"schema_version": 1, "kind": "actions-results-dns",
              "hostname": host, "status": value["status"], "timeout_seconds": 10,
              "addresses": addresses}
    elapsed = value.get("elapsed_seconds")
    if isinstance(elapsed, (int, float)) and math.isfinite(elapsed) and elapsed >= 0:
        result["elapsed_seconds"] = elapsed
    if isinstance(value.get("error_code"), int):
        result["error_code"] = value["error_code"]
    return jbytes(result)


def read_sidecar(root: Path) -> dict[str, str]:
    listed = {}
    for line in regular(root / "SHA256SUMS", limit=4 * 1024 * 1024).decode().splitlines():
        checksum, name = line.split("  ", 1)
        member(name)
        require(SHA.fullmatch(checksum) is not None and name not in listed,
                "Invalid or duplicate source checksum entry.")
        listed[name] = checksum
    require(bool(listed), "Empty source checksum manifest.")
    return listed


def checked_file(root: Path, listed: dict, relative: str) -> bytes:
    member(relative)
    path = root / relative
    require(path.resolve().is_relative_to(root), "Source path leaves the raw review.")
    for parent in (path, *path.parents):
        if parent == root:
            break
        require(not parent.is_symlink(), "Linked source files are not accepted.")
    require(relative in listed, "Selected input has no source checksum.")
    data = regular(path)
    require(sha(data) == listed[relative], "Selected input source checksum mismatch.")
    return data


def named_attachment(entry: dict, name: str, suffix: str) -> bool:
    readable = entry.get("suggestedHumanReadableName", "")
    path = entry.get("path", "")
    return (isinstance(path, str) and path.endswith(suffix) and isinstance(readable, str)
            and (readable in (name, name + suffix) or readable.startswith(name + "_")
                 or readable.startswith(name + suffix + "_")))


def bundle(args: argparse.Namespace) -> int:
    require(args.source_sha == SOURCE, "The recovery source must match the frozen final candidate.")
    require(RUN.fullmatch(args.run_url) is not None, "An exact capture-run URL is required.")
    require(re.fullmatch(r"[0-9a-f]{40}", args.workflow_sha) is not None,
            "An exact capture workflow SHA is required.")
    root, output = args.review.resolve(), args.output_dir.resolve()
    require(root != output and not output.is_relative_to(root),
            "The transport output must be outside the raw review.")
    require(not output.exists() or (output.is_dir() and not any(output.iterdir())),
            "The transport output directory must be empty.")
    require(not args.archive.exists() and not args.receipt.exists(), "Transport outputs already exist.")
    require(not args.archive.resolve().is_relative_to(output)
            and not args.receipt.resolve().is_relative_to(output),
            "Archive and transport receipt must be outside the payload directory.")
    problems, warnings, payloads = [], [], {}
    try:
        listed = read_sidecar(root)
    except (OSError, ValueError, TypeError):
        listed = {}
        problems.append("invalid-or-missing-source-SHA256SUMS")

    def copied(relative: str, target: str | None = None) -> bytes | None:
        try:
            data = checked_file(root, listed, relative)
            if relative.endswith(".json"):
                strict_json(data)
            payloads[target or relative] = data
            return data
        except (OSError, ValueError, TypeError):
            problems.append("unverified-input:" + relative)
            return None

    for name in ROOT_JSON:
        copied(name)
    try:
        require(source_pins(payloads["source-manifests.json"]) == SOURCES,
                "Source pins differ from the frozen capture sources.")
    except (KeyError, TypeError, ValueError):
        problems.append("source-pins-do-not-match")
    try:
        build_ok = checked_file(root, listed, "candidate-build.exit").strip() == b"0"
    except (OSError, ValueError):
        build_ok = False
    if not build_ok:
        problems.append("candidate-build-not-passed")
    integrity = strict_json(payloads.get("source-integrity.json", b"{}"))
    if integrity != {"passed": True, "changed_original_files": []}:
        problems.append("original-ios-sources-changed")
    gates = {}
    for gate in GATES:
        try:
            valid = passed_gate(payloads[gate + ".summary.json"], payloads[gate + ".test-count.json"], GATES[gate])
        except (KeyError, TypeError, ValueError):
            valid = False
        gates[gate] = {"expected_methods": GATES[gate], "passed": valid}
        if not valid:
            problems.append("gate-not-passed:" + gate)

    try:
        attachments = strict_json(checked_file(root, listed, "selected-attachments.json"))["attachments"]
        require(isinstance(attachments, list), "Invalid attachment list.")
        require(all(isinstance(entry, dict) for entry in attachments), "Invalid attachment entry.")
    except (OSError, ValueError, TypeError, KeyError):
        attachments = []
        problems.append("invalid-or-missing-selected-attachments")
    retained, used_sources = [], set()
    for name, suffix in ATTACHMENTS.items():
        gate = ("results-ui-scope" if "-scope-" in name or name in SCOPE_NAMES or any(name == ROLE + "-" + extra or name == ROLE + "-" + extra + "-frame" for extra in EXTRA_SCENES)
                else "results-ui-dark" if "-dark-" in name else "results-ui-light")
        matches = [entry for entry in attachments if named_attachment(entry, name, suffix)
                   and entry.get("path", "").startswith(gate + "-screenshots/")]
        if not matches:
            problems.append("missing-attachment:" + name)
            continue
        # The same theme picker is revisited during the queue/relaunch checks. Retain
        # its first screenshot from the principal journey and record that choice.
        entry = matches[0]
        relative = entry["path"]
        if relative in used_sources:
            problems.append("reused-attachment-source:" + name)
            continue
        target = "attachments/" + name + suffix
        data = copied(relative, target)
        if data is None:
            continue
        try:
            require(entry.get("sha256", sha(data)) == sha(data), "Attachment checksum disagrees.")
            require(entry.get("bytes", len(data)) == len(data), "Attachment size disagrees.")
            if suffix == ".png":
                png_size(data)
        except (ValueError, TypeError):
            payloads.pop(target, None)
            problems.append("invalid-attachment:" + name)
            continue
        used_sources.add(relative)
        retained.append({"path": target, "source_path": relative, "gate": gate, "matching_visits": len(matches), "retained_visit": 1, "bytes": len(data),
                         "sha256": sha(data), "suggestedHumanReadableName": entry["suggestedHumanReadableName"],
                         "exportedFileName": Path(target).name})
    for name in SCENE_FRAME_NAMES:
        try:
            frame = strict_json(payloads["attachments/" + name + ".json"])
            shot = name.removesuffix("-frame")
            mode = "dark" if "-dark-" in name else "light"
            viewport = frame.get("viewport", {})
            require(frame.get("kind") == "result-scene-frame" and frame.get("role") == ROLE
                    and frame.get("appearance") == mode and frame.get("screenshot_name") == shot
                    and viewport.get("kind") == "window_points" and viewport.get("width", 0) > 0
                    and viewport.get("height", 0) > 0
                    and frame.get("screenshot_pixels") == png_size(payloads["attachments/" + shot + ".png"]),
                    "Scene frame does not correspond to its PNG.")
        except (KeyError, TypeError, ValueError):
            problems.append("scene-frame-not-passed:" + name)
    for mode, name in zip(("light", "dark"), COVERAGE_NAMES):
        try:
            coverage = strict_json(payloads["attachments/" + name + ".json"])
            require(coverage.get("kind") == "result-scene-coverage" and coverage.get("role") == ROLE
                    and coverage.get("theme") == mode and coverage.get("passed") is True,
                    "Coverage receipt has the wrong identity or result.")
            for scene in SCENES:
                require(coverage["scenes"].get(mode + "-" + scene) == "captured", "A required scene was not captured.")
        except (KeyError, TypeError, ValueError):
            problems.append("scene-coverage-incomplete:" + name)
    for name in SCOPE_NAMES:
        try:
            record = strict_json(payloads["attachments/" + name + ".json"])
            require(record.get("kind") == "result-scope-journey" and record.get("role") == ROLE
                    and record.get("passed") is True and len(record.get("checks", [])) == 7,
                    "Scope mutation journey did not pass.")
        except (KeyError, TypeError, ValueError):
            problems.append("scope-journey-not-passed")
    payloads["selected-attachments.json"] = jbytes({
        "attachments": retained, "scope": "Fixed native result-action PNG/JSON allowlist; every screenshot retains its method, source and exact bytes.",
        "raw_selected_attachments_sha256": listed.get("selected-attachments.json"),
    })
    for name, path in (("dns-initial.json", args.dns_initial), ("dns-final.json", args.dns_final)):
        try:
            payloads[name] = sanitized_dns(path)
        except (OSError, ValueError, TypeError, KeyError):
            payloads[name] = jbytes({"schema_version": 1, "kind": "actions-results-dns",
                                    "hostname": None, "status": "invalid",
                                    "timeout_seconds": 10, "addresses": []})
            warnings.append("diagnostic-unavailable:" + name)
    counts = {
        "app_pngs": sum("attachments/" + name + ".png" in payloads for name in APP_PNG_NAMES),
        "scene_frames": sum("attachments/" + name + ".json" in payloads for name in SCENE_FRAME_NAMES),
        "scene_coverage_receipts": sum("attachments/" + name + ".json" in payloads for name in COVERAGE_NAMES),
        "scope_receipts": sum("attachments/" + name + ".json" in payloads for name in SCOPE_NAMES),
        "diagnostic_pngs": sum("attachments/" + name + ".png" in payloads for name in DIAGNOSTIC_PNG_NAMES),
        "diagnostic_receipts": sum("attachments/" + name + ".json" in payloads for name in DIAGNOSTIC_JSON_NAMES),
    }
    complete = not problems
    identity = {"run_url": args.run_url, "source_sha": SOURCE,
                "workflow_sha": args.workflow_sha, "generator_sha256": file_sha(Path(__file__))}
    payloads["capture-recovery.json"] = jbytes({
        "schema_version": 1, "kind": "native-visual-capture-recovery", **identity,
        "sources": SOURCES, "role": ROLE, "feature_source_sha": VISUAL, "capture_only": ROLE == "before", "complete": complete,
        "original_execution": ORIGINAL, "candidate_build_passed": build_ok,
        "gates": gates, "counts": counts, "problems": problems, "warnings": warnings,
        "boundary": "Before builds unchanged upstream and captures four result lists in both appearances. "
                    "After runs the complete unit suite and three serial native UI journeys on its exact source. "
                    "Long press exercises the production contextMenu; physical mouse/device acceptance is not claimed.",
    })
    payloads["file-manifest.json"] = jbytes({
        "files": [{"path": name, "bytes": len(data), "sha256": sha(data)}
                  for name, data in sorted(payloads.items())],
        "coverage": "Every payload file except this file-manifest.json itself.",
    })
    output.mkdir(parents=True, exist_ok=True)
    for name, data in sorted(payloads.items()):
        write_new(output / name, data)
    memory = io.BytesIO()
    with zipfile.ZipFile(memory, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for name, data in sorted(payloads.items()):
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = (stat.S_IFREG | 0o644) << 16
            archive.writestr(info, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=6)
    archive_data = memory.getvalue()
    if len(archive_data) > MAX_ARCHIVE:
        write_new(args.receipt, jbytes({"schema_version": 1, **identity, "complete": False,
                                       "archive_written": False, "archive_bytes": len(archive_data),
                                       "problems": [*problems, "archive-exceeds-24-MiB"]}))
        raise Invalid("Transport ZIP exceeds 24 MiB; no transport archive was written.")
    receipt = {
        "schema_version": 1, "kind": "native-visual-transport", **identity,
        "complete": complete, "archive_bytes": len(archive_data), "archive_sha256": sha(archive_data),
        "chunk_bytes": CHUNK_BYTES, "parts": math.ceil(len(archive_data) / CHUNK_BYTES),
        "file_count": len(payloads), "file_manifest_sha256": sha(payloads["file-manifest.json"]),
        "counts": counts, "problems": problems,
    }
    verify_archive(archive_data, receipt)
    write_new(args.archive, archive_data)
    write_new(args.receipt, jbytes(receipt))
    print(json.dumps({"complete": complete, "archive_bytes": len(archive_data),
                      "archive_sha256": sha(archive_data), "counts": counts, "problems": problems}))
    return 0 if complete else 1


def verify_archive(data: bytes, receipt: dict) -> None:
    require(0 < len(data) <= MAX_ARCHIVE, "Archive violates the 24 MiB transport bound.")
    require(receipt.get("kind") == "native-visual-transport" and receipt.get("schema_version") == 1
            and type(receipt.get("complete")) is bool, "Invalid transport receipt.")
    require(receipt.get("archive_bytes") == len(data) and receipt.get("archive_sha256") == sha(data),
            "Archive size or total SHA-256 mismatch.")
    require(receipt.get("chunk_bytes") == CHUNK_BYTES
            and receipt.get("parts") == math.ceil(len(data) / CHUNK_BYTES), "Invalid part geometry.")
    require(receipt.get("source_sha") == SOURCE and RUN.fullmatch(receipt.get("run_url", "")) is not None
            and re.fullmatch(r"[0-9a-f]{40}", receipt.get("workflow_sha", "")) is not None
            and SHA.fullmatch(receipt.get("generator_sha256", "")) is not None,
            "Invalid receipt source/run identity.")
    payloads = {}
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        infos = archive.infolist()
        require(len(infos) <= len(ALLOWED) and len(infos) == len({info.filename for info in infos}),
                "Duplicate or excessive ZIP member set.")
        expanded = 0
        for info in infos:
            name = member(info.filename)
            require(name in ALLOWED and not info.is_dir() and not (info.flag_bits & 1),
                    "ZIP contains a file outside the PNG/JSON allowlist.")
            kind = stat.S_IFMT((info.external_attr >> 16) & 0xffff)
            require(kind in (0, stat.S_IFREG), "ZIP contains a linked or special member.")
            expanded += info.file_size
            require(info.file_size <= MAX_EXPANDED and expanded <= MAX_EXPANDED,
                    "ZIP expansion exceeds its bound.")
            payloads[name] = archive.read(info)  # Also checks ZIP CRC.
            if name.endswith(".png"):
                png_size(payloads[name])
            else:
                strict_json(payloads[name])
    require("file-manifest.json" in payloads and "capture-recovery.json" in payloads,
            "ZIP lacks the required verification manifests.")
    require(len(payloads) == receipt.get("file_count")
            and sha(payloads["file-manifest.json"]) == receipt.get("file_manifest_sha256"),
            "ZIP file-count or manifest identity differs from the receipt.")
    manifest = strict_json(payloads["file-manifest.json"])["files"]
    require(len(manifest) == len({entry["path"] for entry in manifest}), "Duplicate file-manifest entry.")
    require({entry["path"] for entry in manifest} == set(payloads) - {"file-manifest.json"},
            "File manifest does not cover the exact retained payload.")
    for entry in manifest:
        actual = payloads[entry["path"]]
        require(entry["bytes"] == len(actual) and entry["sha256"] == sha(actual),
                "File-manifest size or SHA-256 mismatch.")
    recovery = strict_json(payloads["capture-recovery.json"])
    require(all(recovery.get(key) == receipt.get(key)
                for key in ("run_url", "source_sha", "workflow_sha", "generator_sha256", "complete")),
            "Capture provenance differs from the transport receipt.")
    require(recovery.get("original_execution") == ORIGINAL and recovery.get("sources") == SOURCES,
            "Original-run failure or frozen source attribution was changed.")
    if receipt["complete"]:
        require(set(payloads) == ALLOWED and not recovery.get("problems")
                and recovery.get("candidate_build_passed") is True,
                "A complete receipt lacks required captures or the build gate.")
        require(source_pins(payloads["source-manifests.json"]) == SOURCES, "Frozen source pins differ.")
        require(strict_json(payloads["source-integrity.json"]) == {"passed": True, "changed_original_files": []},
                "Original iOS source integrity failed.")
        for gate in GATES:
            require(passed_gate(payloads[gate + ".summary.json"], payloads[gate + ".test-count.json"], GATES[gate]),
                    "A complete receipt has a failing capture/probe gate.")
        for name in COMPOSER_NAMES:
            require(passed_composer(payloads["attachments/" + name + ".json"],
                                   payloads["attachments/" + name.removesuffix("-composer-appearance") + ".png"], name),
                    "A complete receipt has a failing native composer appearance gate.")


def line(kind: str, value: dict) -> str:
    return PREFIX + kind + " " + json.dumps(value, separators=(",", ":"), sort_keys=True, allow_nan=False)


def emit(args: argparse.Namespace) -> int:
    data = regular(args.archive, limit=MAX_ARCHIVE)
    receipt = strict_json(regular(args.receipt, limit=65536))
    verify_archive(data, receipt)
    identity = {"bytes": len(data), "sha256": sha(data), "parts": receipt["parts"],
                "receipt_sha256": sha(jbytes(receipt))}
    print(line("BEGIN", {**identity, "chunk_bytes": CHUNK_BYTES, "receipt": receipt}), flush=True)
    for index, offset in enumerate(range(0, len(data), CHUNK_BYTES)):
        part = data[offset:offset + CHUNK_BYTES]
        print(line("PART", {"index": index, "bytes": len(part), "sha256": sha(part),
                            "data": base64.b64encode(part).decode("ascii")}), flush=True)
    print(line("END", identity), flush=True)
    return 0  # A valid diagnostic archive may be emitted even when complete is false.


def decode(args: argparse.Namespace) -> int:
    require(not args.output.exists() and not args.receipt.exists(), "Decode outputs already exist.")
    header, ended, parts, expected_index = None, False, [], 0
    with args.log.open("r", encoding="utf-8", errors="strict") as log:
        for source_line in log:
            marker = source_line.find(PREFIX)
            if marker < 0:
                continue
            text = source_line[marker:].strip()
            require(len(text) <= 65536, "Oversized transport line.")
            match = re.fullmatch(r"FERRY_COMPARE_V1_(BEGIN|PART|END) (\{.*\})", text)
            require(match is not None, "Malformed transport marker.")
            kind, encoded = match.groups()
            value = strict_json(encoded)
            require(isinstance(value, dict), "Transport line is not a JSON object.")
            if kind == "BEGIN":
                require(header is None and not ended, "Duplicate transport BEGIN.")
                require(type(value.get("bytes")) is int and 0 < value["bytes"] <= MAX_ARCHIVE
                        and value.get("chunk_bytes") == CHUNK_BYTES
                        and type(value.get("parts")) is int
                        and value["parts"] == math.ceil(value["bytes"] / CHUNK_BYTES)
                        and SHA.fullmatch(value.get("sha256", "")) is not None,
                        "Invalid bounded transport header.")
                receipt = value.get("receipt")
                require(isinstance(receipt, dict) and value.get("receipt_sha256") == sha(jbytes(receipt)),
                        "Transport receipt SHA-256 mismatch.")
                require(receipt.get("archive_sha256") == value["sha256"]
                        and receipt.get("archive_bytes") == value["bytes"]
                        and receipt.get("parts") == value["parts"],
                        "Header and receipt identities disagree.")
                header = value
            elif kind == "PART":
                require(header is not None and not ended, "PART outside its BEGIN/END.")
                require(type(value.get("index")) is int and value["index"] == expected_index
                        and expected_index < header["parts"], "Missing, duplicate, or out-of-order PART.")
                encoded_part = value.get("data")
                require(isinstance(encoded_part, str) and len(encoded_part) <= 4 * math.ceil(CHUNK_BYTES / 3),
                        "Oversized or invalid base64 part.")
                try:
                    part = base64.b64decode(encoded_part, validate=True)
                except (ValueError, binascii.Error) as error:
                    raise Invalid("Invalid base64 payload.") from error
                expected_bytes = min(CHUNK_BYTES, header["bytes"] - expected_index * CHUNK_BYTES)
                require(len(part) == expected_bytes and value.get("bytes") == len(part)
                        and value.get("sha256") == sha(part), "PART byte count or SHA-256 mismatch.")
                parts.append(part)
                expected_index += 1
            else:
                require(header is not None and not ended and expected_index == header["parts"],
                        "Premature, duplicate, or incomplete END.")
                require(value == {key: header[key] for key in ("bytes", "sha256", "parts", "receipt_sha256")},
                        "END identity differs from BEGIN.")
                ended = True
    require(header is not None and ended and expected_index == header["parts"],
            "Truncated or missing transport stream.")
    data = b"".join(parts)
    receipt = header["receipt"]
    verify_archive(data, receipt)
    write_new(args.output, data)
    decoded = {**receipt, "transport_verified": True, "zip_crc_and_file_sha256_verified": True,
               "source_log_sha256": file_sha(args.log)}
    write_new(args.receipt, jbytes(decoded))
    print(json.dumps({"transport_verified": True, "complete": receipt["complete"],
                      "archive_bytes": len(data), "archive_sha256": sha(data)}))
    return 0 if receipt["complete"] else 1


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    command = commands.add_parser("dns")
    command.add_argument("--output", type=Path, required=True)
    command = commands.add_parser("bundle")
    for argument in ("review", "output-dir", "archive", "receipt", "dns-initial", "dns-final"):
        command.add_argument("--" + argument, type=Path, required=True)
    for argument in ("run-url", "source-sha", "workflow-sha"):
        command.add_argument("--" + argument, required=True)
    command = commands.add_parser("emit")
    for argument in ("archive", "receipt"):
        command.add_argument("--" + argument, type=Path, required=True)
    command = commands.add_parser("decode")
    for argument in ("log", "output", "receipt"):
        command.add_argument("--" + argument, type=Path, required=True)
    args = parser.parse_args()
    try:
        return {"dns": dns, "bundle": bundle, "emit": emit, "decode": decode}[args.command](args)
    except (OSError, ValueError, TypeError, KeyError, zipfile.BadZipFile, zlib.error) as error:
        # Exceptions from DNS resolver output are sanitized inside dns(); no source URL is printed.
        print("visual_evidence_transport: " + str(error), file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
