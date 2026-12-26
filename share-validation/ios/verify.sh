#!/usr/bin/env bash
set -euo pipefail
umask 077
export DEVELOPER_DIR=/Applications/Xcode_26.6.app/Contents/Developer
[[ "$(uname -m)" == x86_64 ]]
build="$RUNNER_TEMP/verify"
mkdir -p "$build"
helper="$GITHUB_WORKSPACE/harness/share-validation/ios"
cd "$build"
[[ "$EXPECTED" =~ ^[0-9a-f]{40}$ ]]
[[ "$(cat "$RUNNER_TEMP/server.sha")" == "$EXPECTED" ]]
chmod +x "$RUNNER_TEMP/ferry"
"$RUNNER_TEMP/ferry" -data-dir "$build/ferry-data" >"$build/server.log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; rm -f "$RUNNER_TEMP/ios-share-local.json"' EXIT
for i in {1..30}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 "$helper/check.py" seed
udid=$(xcrun simctl list devices available -j | python3 -c '
import sys, json, re
devices=json.load(sys.stdin)["devices"]
available=[(tuple(map(int,key.split("iOS-")[-1].split("-"))),d["name"],d["udid"])
           for key in devices if "SimRuntime.iOS-26-" in key
           for d in devices[key] if re.fullmatch(r"iPhone \d+ Pro",d["name"])]
if not available: sys.exit("No available iPhone Pro running iOS 26")
runtime, name, udid=max(available)
print(name, runtime, file=sys.stderr)
print(udid)')

echo "Booting simulator and preparing the downloaded products"
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" > "$build/boot.log" &
boot=$!
tar xzf "$RUNNER_TEMP/sim-build.tar.gz"
[[ "$(cat source.sha)" == "$EXPECTED" ]]
echo "Testing $EXPECTED"
cmp ReceiptSender.app/Receipt.pdf "$helper/../sender/assets/Receipt.pdf"
echo "Installing ReceiptSender"
xcrun simctl install "$udid" ReceiptSender.app
manifest=(*.xctestrun)
wait "$boot" || { tail -10 "$build/boot.log"; exit 1; }
echo "Run direct file provider share in iOS"
# Preserve the server-side receipt even if the test runner is slow to finalize.
python3 -u "$helper/check.py" observe &
observer=$!
# Inspect only the test sender's synthetic receipt, never the user's data or an extension path.
sender=$(xcrun simctl get_app_container "$udid" org.example.FerryReceiptSender data)
python3 -u - "$sender/tmp" <<'PY_WATCH' &
import time,sys
from pathlib import Path
root=Path(sys.argv[1])
old=(0,0)
for i in range(2100):
    counts=(sum(1 for p in root.glob('*/Receipt.pdf') if p.is_file()),
            sum(1 for p in root.glob('TemporaryItems/*/Receipt.pdf') if p.is_file()))
    if counts != old:
        print('Sender source and system-staged PDF counts:', *counts)
        old=counts
    time.sleep(0.35)
PY_WATCH
watcher=$!
status=0
xcodebuild test-without-building -xctestrun "${manifest[0]}" -destination "platform=iOS Simulator,id=$udid" \
  -only-testing:FerryUITests/IncomingShareJourney/testSendReceipt -parallel-testing-enabled NO \
  -resultBundlePath "$build/Journey.xcresult" 2>&1 | tee "$build/result.log" | awk '
  /Test Suite |Test Case |Testing started|error:|SHARE_UI|SUCCEEDED|Cannot create a temporary file|test failure|Launch .*Ferry|Tap .*Ferry|Waiting .*exist|Receipt delivered/ &&
    !/Bearer|Authorization|password|token|secret/ { print substr($0,1,320); fflush() }' || status=$?
kill "$watcher" "$observer" 2>/dev/null || true

python3 "$helper/check.py" verify
exit "$status"
