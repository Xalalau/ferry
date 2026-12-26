#!/usr/bin/env bash
set -euo pipefail
umask 077
export DEVELOPER_DIR=/Applications/Xcode_26.6.app/Contents/Developer
[[ "$(uname -m)" == x86_64 ]]
build="$RUNNER_TEMP/verify"
mkdir -p "$build"
helper="$GITHUB_WORKSPACE/harness/share-validation/ios"
cd "$build"
xcodebuild -version
udid=$(xcrun simctl list devices available -j | python3 -c '
import sys, json, re
devices=json.load(sys.stdin)["devices"]
available=[(tuple(map(int,key.split("iOS-")[-1].split("-"))),d["name"],d["udid"])
           for key in devices if "SimRuntime.iOS-26-" in key
           for d in devices[key] if re.fullmatch(r"iPhone \d+ Pro( Max)?",d["name"])]
if not available: sys.exit("No available iPhone Pro running iOS 26")
runtime, name, udid=max(available)
print(name, runtime, file=sys.stderr)
print(udid)')

echo "Booting simulator and preparing the downloaded products"
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" > "$build/boot.log" &
boot=$!
tar xzf "$RUNNER_TEMP/sim-build.tar.gz"
echo "Installing ReceiptSender"
xcrun simctl install "$udid" ReceiptSender.app
chmod +x "$RUNNER_TEMP/ferry"
"$RUNNER_TEMP/ferry" -data-dir "$build/ferry-data" >"$build/server.log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; rm -f "$RUNNER_TEMP/ios-share-local.json"' EXIT
for i in {1..30}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 "$helper/check.py" seed
manifest=(*.xctestrun)
wait "$boot" || { tail -10 "$build/boot.log"; exit 1; }
echo "Run direct file provider share in iOS"
status=0
xcodebuild test-without-building -xctestrun "${manifest[0]}" -destination "platform=iOS Simulator,id=$udid" \
  -only-testing:FerryUITests/IncomingShareJourney/testSendReceipt -parallel-testing-enabled NO \
  -resultBundlePath "$build/Journey.xcresult" 2>&1 | tee "$build/result.log" | awk '
  /Test Suite |Test Case |Testing started|error:|SUCCEEDED|Cannot create a temporary file|test failure|Launch .*Ferry|Tap .*Ferry|Waiting .*exist|Receipt delivered/ &&
    !/Bearer|Authorization|password|token|secret/ { print substr($0,1,320); fflush() }' || status=$?
grep -E "error:|Test Case |Test Suite |failed|SUCCEEDED|Testing started|Executed |Cannot load representation|Cannot create a temporary file" "$build/result.log" | grep -vEi "Bearer|Authorization|token|password|secret" |cut -c1-1800 |tail -24 || true
if (( status )); then
    xcrun simctl spawn "$udid" log show --last 5m --predicate 'process == "FerryShare" AND subsystem == "com.apple.foundation.NSItemProvider"' 2>/dev/null |grep -Ei "error|fail" |tail -8 |cut -c1-1750 || true
fi
python3 "$helper/check.py" verify
exit "$status"
