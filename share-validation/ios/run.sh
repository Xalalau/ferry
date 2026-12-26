#!/usr/bin/env bash
set -euo pipefail
umask 077
root="$GITHUB_WORKSPACE/source"
helper="$GITHUB_WORKSPACE/harness/share-validation/ios"
build="$RUNNER_TEMP/ios-share-build"
sender="$build/ReceiptSender.app"
mkdir -p "$sender"
cd "$root"
DEVELOPER_DIR=$(python3 - <<'PYX'
import glob, re
versions = [(tuple(map(int,m[1].split('.'))), path) for path in glob.glob('/Applications/Xcode_26*.app')
            if (m := re.search(r'Xcode_(26(?:\.\d+)*)\.app$', path))]
if not versions: raise SystemExit('No Xcode 26.x available')
print(max(versions)[1]+'/Contents/Developer')
PYX
)
export DEVELOPER_DIR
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
server=""
builder=""
boot=""
xcode=""
cleanup() {
    for pid in "$xcode" "$server" "$builder" "$boot"; do
        if [[ -n "$pid" ]]; then kill "$pid" 2>/dev/null || true; fi
    done
    rm -f "$RUNNER_TEMP/ios-share-local.json"
}
trap cleanup EXIT
filter_log() {
    awk '
    /^(SwiftCompile|CompileSwift|SwiftDriver|Ld |CodeSign )/ { if (++n%35 == 1) { print "Build step", n, $1; fflush() } }
    /error:|Test Case |Test Suite |failed|SUCCEEDED|Testing started|Executed |Cannot load representation|Cannot create a temporary file/ &&
      !/Bearer|Authorization|token|password|secret|swift-frontend|swiftc / { print substr($0,1,2000); fflush() }
  '
}
cp "$helper/IncomingShareJourney.swift" ios/Ferry/FerryUITests/
options=(-project ios/Ferry/Ferry.xcodeproj -scheme Ferry
         -destination "platform=iOS Simulator,id=$udid" -derivedDataPath "$build/derived"
         -only-testing:FerryUITests/IncomingShareJourney/testSendReceipt)
echo "Booting simulator and building server, sender and Ferry"
xcrun simctl bootstatus "$udid" -b >"$build/boot.log" &
boot=$!
go build -ldflags="-s -w" -o "$build/ferry" ./cmd/ferry &
builder=$!
( xcodebuild build-for-testing "${options[@]}" 2>&1 | filter_log ) &
xcode=$!
cp "$helper"/../sender/assets/{Receipt.pdf,Photo.png} "$sender/"
python3 - "$sender/Info.plist" <<'PY'
import plistlib,sys
with open(sys.argv[1],'wb') as f:
    plistlib.dump(dict(CFBundleIdentifier='org.example.FerryReceiptSender',
        CFBundleDisplayName='Receipt Sender',CFBundleName='ReceiptSender',CFBundleExecutable='ReceiptSender',
        CFBundlePackageType='APPL',CFBundleShortVersionString='1.0',CFBundleVersion='1',
        CFBundleSupportedPlatforms=['iPhoneSimulator'],MinimumOSVersion='26.0',UIDeviceFamily=[1],
        UILaunchScreen={},UIApplicationSceneManifest=dict(UIApplicationSupportsMultipleScenes=False)),f)
PY
sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
xcrun --sdk iphonesimulator swiftc -sdk "$sdk" -target "$(uname -m)-apple-ios26.0-simulator" \
    -parse-as-library -swift-version 5 "$helper/Sender.swift" -o "$sender/ReceiptSender"
codesign --force --sign - "$sender"
echo "Sender built, waiting for simulator"
wait "$boot" || { tail -10 "$build/boot.log"; exit 1; }
boot=""
xcrun simctl install "$udid" "$sender"

wait "$builder"
builder=""
"$build/ferry" -data-dir "$build/ferry-data" >"$build/server.log" 2>&1 &
server=$!
for i in {1..30}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 "$helper/check.py" seed
wait "$xcode"
xcode=""
echo "Running the temporary PDF share on the simulator"
xcodebuild test-without-building "${options[@]}" -parallel-testing-enabled NO \
    -resultBundlePath "$build/Journey.xcresult" 2>&1 | filter_log
python3 "$helper/check.py" verify
