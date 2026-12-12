import datetime
import os
import re
from common import INPUTS, PIN, android_inputs, write_json

source = os.environ["FERRY_SOURCE_COMMIT"]
ref = os.environ["FERRY_SOURCE_REF"]
assert os.environ["GITHUB_REPOSITORY"] == "Xalalau/ferry", "Run only in the fork"
assert os.environ["GITHUB_EVENT_NAME"] == "workflow_dispatch", "Manual dispatch required"
assert re.fullmatch(r"[0-9a-f]{40}", source), "Use the exact published source SHA"
assert re.fullmatch(r"refs/heads/[a-zA-Z0-9._/-]+", ref), "Use an explicit fork branch ref"
assert os.environ["CHECKED_OUT_COMMIT"] == source, "Source checkout differs from requested SHA"
assert os.environ["ANCHOR_BEFORE_COMMIT"] == source, "Candidate branch differs from the source SHA"
assert os.environ["REVIEW_COMMIT"] == os.environ["GITHUB_SHA"], "Wrong validation harness checkout"
inputs = android_inputs()
write_json(INPUTS, inputs)
write_json(PIN, {
    "repository": "Xalalau/ferry",
    "source_ref": ref,
    "source_commit": source,
    "checked_out_commit": os.environ["CHECKED_OUT_COMMIT"],
    "candidate_ref_commit_before": os.environ["ANCHOR_BEFORE_COMMIT"],
    "verified_before_build_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
    "workflow_commit": os.environ["GITHUB_SHA"],
})
print("Exact candidate checkout verified; recorded " + str(len(inputs)) + " Android input hashes.")
