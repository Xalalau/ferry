import base64
import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import xml.etree.ElementTree as ET
from common import ARTIFACT, CERTIFICATE, INPUTS, PIN, SOURCE, android_inputs, write_json

source = os.environ["FERRY_SOURCE_COMMIT"]
assert os.environ["CHECKED_OUT_COMMIT"] == source
assert os.environ["ANCHOR_AFTER_COMMIT"] == source, "Candidate ref moved during the build; rebuild the intended source"
pin = json.loads(PIN.read_text())
assert pin["source_commit"] == source and pin["candidate_ref_commit_before"] == source
pin["candidate_ref_commit_after"] = os.environ["ANCHOR_AFTER_COMMIT"]
pin["verified_after_build_at"] = datetime.datetime.now(datetime.timezone.utc).isoformat()

inputs = json.loads(INPUTS.read_text())
assert android_inputs() == inputs, "Android source inputs changed during the build"
inputs_sha = hashlib.sha256(json.dumps(inputs, sort_keys=True, separators=(",", ":")).encode()).hexdigest()
totals = dict(suites=0, tests=0, failures=0, errors=0, skipped=0)
reports = sorted((SOURCE / "android/app/build/test-results/testDebugUnitTest").glob("TEST-*.xml"))
assert reports, "No unit test results"
for report in reports:
    root = ET.parse(report).getroot()
    suites = [root] if root.tag == "testsuite" else list(root.findall("testsuite"))
    for suite in suites:
        totals["suites"] += 1
        for key in ("tests", "failures", "errors", "skipped"):
            totals[key] += int(suite.get(key, 0))
assert totals["tests"] > 0 and all(totals[key] == 0 for key in ("failures", "errors", "skipped")), totals

lint_file = SOURCE / "android/app/build/reports/lint-results-release.xml"
severity = {}
for issue in ET.parse(lint_file).getroot().findall("issue"):
    key = issue.get("severity", "unknown")
    severity[key] = severity.get(key, 0) + 1
assert severity.get("Error", 0) == 0 and severity.get("Fatal", 0) == 0, severity

metadata = json.loads((SOURCE / "android/app/build/outputs/apk/release/output-metadata.json").read_text())
assert metadata["variantName"] == "release"
assert len(metadata["elements"]) == 1, "Expected one universal Release APK"
entry = metadata["elements"][0]
built = SOURCE / "android/app/build/outputs/apk/release" / entry["outputFile"]
assert built.is_file() and built.suffix == ".apk"
sdk = Path(os.environ["ANDROID_HOME"]) / "build-tools/37.0.0"

def checked(args):
    result = subprocess.run([str(value) for value in args], capture_output=True, text=True, check=True)
    return result.stdout + result.stderr

signature = checked([sdk / "apksigner", "verify", "--verbose", "--print-certs", "--print-certs-pem", built])
assert re.search(r"^Verified using v2 scheme.*:\s*true\s*$", signature, re.M), "Signature v2 did not verify"
assert re.search(r"^Number of signers: 1\s*$", signature, re.M), "Expected one signer"
pems = re.findall(r"-----BEGIN CERTIFICATE-----\s*(.*?)\s*-----END CERTIFICATE-----", signature, re.S)
assert pems, "Missing public signing certificate"
certificates = sorted({hashlib.sha256(base64.b64decode("".join(value.split()), validate=True)).hexdigest() for value in pems})
assert len(certificates) == 1
certificate_sha = certificates[0]
assert certificate_sha == CERTIFICATE.read_text().strip(), "APK certificate differs from the generated ephemeral identity"
alignment = checked([sdk / "zipalign", "-c", "4", built])
badging = checked([sdk / "aapt2", "dump", "badging", built])
assert not re.search(r"^\s*application-debuggable(?:\s|$)", badging, re.M), "Release APK is debuggable"
package = re.search(r"^package: name='([^']+)' versionCode='([^']+)' versionName='([^']*)'", badging, re.M)
assert package and package.groups() == (metadata["applicationId"], str(entry["versionCode"]), entry["versionName"])
assert metadata["applicationId"] == "com.max1874.ferry"
assert re.search(r"^minSdkVersion:'26'\s*$", badging, re.M), "Unexpected minimum SDK"
assert re.search(r"^targetSdkVersion:'35'\s*$", badging, re.M), "Unexpected target SDK"

ARTIFACT.mkdir(parents=True, exist_ok=False)
apk_name = "ferry-release-" + source[:12] + ".apk"
apk = ARTIFACT / apk_name
shutil.copyfile(built, apk)
apk_sha = hashlib.sha256(apk.read_bytes()).hexdigest()
assert apk_sha == hashlib.sha256(built.read_bytes()).hexdigest()
write_json(ARTIFACT / "source-pin.json", pin)
write_json(ARTIFACT / "source-inputs.json", {
    "source_commit": source, "files": inputs, "aggregate_sha256": inputs_sha, "unchanged_after_build": True,
})
write_json(ARTIFACT / "test-summary.json", totals)
write_json(ARTIFACT / "lint-summary.json", severity)
(ARTIFACT / "signature-verification.txt").write_text(signature)
(ARTIFACT / "alignment-verification.txt").write_text(alignment or "zipalign verification succeeded.\n")
(ARTIFACT / "apk-badging.txt").write_text(badging)
(ARTIFACT / "certificate-fingerprint.txt").write_text(
    "SHA-256 " + certificate_sha + "\nPurpose: ephemeral review-only identity, not production.\n"
)
record = {
    "repository": "Xalalau/ferry",
    "source_ref": os.environ["FERRY_SOURCE_REF"],
    "source_commit": source,
    "checked_out_commit": os.environ["CHECKED_OUT_COMMIT"],
    "candidate_ref_verified_before_and_after": True,
    "delivery_status": "blocked_pending_final_main_verification",
    "final_main_verification": {
        "status": "pending",
        "required_receipt": "final-main-verification.json",
        "required_remote_ref": "Xalalau/ferry refs/heads/main",
        "required_remote_commit": source,
        "exact_commit_match_required": True,
        "android_tree_match_alone_is_insufficient": True,
        "source_change_requires_rebuild": True,
    },
    "workflow_commit": os.environ["GITHUB_SHA"],
    "workflow_ref": os.environ["GITHUB_REF"],
    "workflow_path_ref": os.environ.get("GITHUB_WORKFLOW_REF", ""),
    "ci_run_id": os.environ["GITHUB_RUN_ID"],
    "ci_run_attempt": os.environ["GITHUB_RUN_ATTEMPT"],
    "ci_run_url": os.environ["GITHUB_SERVER_URL"] + "/" + os.environ["GITHUB_REPOSITORY"] + "/actions/runs/" + os.environ["GITHUB_RUN_ID"],
    "build_command": "./gradlew :app:testDebugUnitTest :app:lintRelease :app:assembleRelease --no-daemon --no-configuration-cache --max-workers=2 --console=plain",
    "variant": "release",
    "application_id": metadata["applicationId"],
    "version_name": entry["versionName"],
    "version_code": entry["versionCode"],
    "minimum_sdk": 26,
    "target_sdk": 35,
    "compile_sdk": 37,
    "build_tools": "37.0.0",
    "apk_file": apk_name,
    "apk_size_bytes": apk.stat().st_size,
    "apk_sha256": apk_sha,
    "signature_verified": True,
    "signature_v2_verified": True,
    "signing_certificate_sha256": certificate_sha,
    "signing": "User-authorized ephemeral review-only Release key; not a production identity.",
    "signing_identity_persistence": "None. Generated in RUNNER_TEMP and removed after the build. No private key or password is exported.",
    "same_test_certificate_as_previous_release": False,
    "upgrade_compatible_with_previous_apks": False,
    "source_inputs_unchanged": True,
    "source_inputs_count": len(inputs),
    "source_inputs_aggregate_sha256": inputs_sha,
    "zip_alignment_verified": True,
    "debuggable": False,
    "debuggable_verification": "aapt2 dump badging: application-debuggable flag absent",
    "test_variant": "debug",
    "lint_variant": "release",
    "test_results": totals,
    "lint_results": severity,
    "java_runtime": checked(["java", "-version"]).strip(),
    "runner_os": os.environ.get("RUNNER_OS", ""),
    "runner_arch": os.environ.get("RUNNER_ARCH", ""),
    "runner_image": os.environ.get("ImageOS", ""),
    "runner_image_version": os.environ.get("ImageVersion", ""),
}
write_json(ARTIFACT / "provenance.json", record)
(ARTIFACT / "README.md").write_text(
    "# Ferry Android Release review APK\n\n[简体中文](README.zh-Hans.md)\n\n"
    "Source: Xalalau/ferry " + os.environ["FERRY_SOURCE_REF"] + " at " + source + ".\n"
    "The exact published candidate ref and checkout were verified before and after the build.\n"
    "The complete Android unit suite, Release lint/build, signature, non-debuggable flag, alignment and APK digest passed.\n\n"
    "Delivery remains blocked until a separate final-main-verification.json confirms that remote Xalalau/ferry refs/heads/main equals this exact source commit. If that source changes, rebuild the APK; matching Android trees alone is insufficient.\n\n"
    "This archive contains the binary .apk and public evidence only. It uses a new ephemeral review-only signing key. "
    "It cannot update an installed APK signed with another key in place. No private key or password is retained or exported.\n"
)
(ARTIFACT / "README.zh-Hans.md").write_text(
    "# Ferry Android Release 审查 APK\n\n[English](README.md)\n\n"
    "源版本：Xalalau/ferry " + os.environ["FERRY_SOURCE_REF"] + "，提交 " + source + "。\n"
    "构建前后均已核对已发布候选分支及检出版本与此精确提交一致。\n"
    "完整 Android 单元测试、Release lint/构建、签名、不可调试标志、对齐及 APK 摘要均已验证。\n\n"
    "只有单独的 final-main-verification.json 收据确认远端 Xalalau/ferry refs/heads/main 与此源提交完全一致后才可交付。源提交变化时必须重新构建；仅 Android 树一致并不充分。\n\n"
    "此制品仅包含二进制 .apk 和公开验证信息。它使用新生成的临时审查测试签名密钥，不能直接覆盖使用其他密钥签名的已安装 APK。私钥与密码均不会保留或导出。\n"
)
allowed = {apk_name, "source-pin.json", "source-inputs.json", "test-summary.json", "lint-summary.json",
           "signature-verification.txt", "alignment-verification.txt", "apk-badging.txt",
           "certificate-fingerprint.txt", "provenance.json", "README.md", "README.zh-Hans.md"}
assert {path.name for path in ARTIFACT.iterdir()} == allowed, "Unexpected public artifact file"
(ARTIFACT / "SHA256SUMS").write_text("".join(
    hashlib.sha256((ARTIFACT / name).read_bytes()).hexdigest() + "  " + name + "\n" for name in sorted(allowed)
))
print(json.dumps(record, indent=2))
with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
    summary.write(
        "## Ferry timezone Release review APK\n\n"
        "- Exact source: " + source + "\n"
        "- Source ref: " + os.environ["FERRY_SOURCE_REF"] + "\n"
        "- APK: " + apk_name + "\n"
        "- APK SHA-256: " + apk_sha + "\n"
        "- Certificate SHA-256: " + certificate_sha + "\n"
        "- Tests: " + str(totals["tests"]) + "; failures/errors/skips: 0\n"
        "- Release lint: " + json.dumps(severity, sort_keys=True) + "\n"
        "- Signature, non-debuggable flag, ZIP alignment and unchanged source inputs: verified\n"
        "- Delivery waits for exact remote-main verification. No deployment or GitHub Release publication.\n"
    )
