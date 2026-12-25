#!/usr/bin/env bash
set -euo pipefail
umask 077
root="$GITHUB_WORKSPACE/source"
helper="$GITHUB_WORKSPACE/harness/share-validation/ios"
evidence="$RUNNER_TEMP/ios-evidence"
build="$RUNNER_TEMP/ios-share-build"
sender="$build/ReceiptSender.app"
mkdir -p "$sender" "$evidence"
cd "$root"
xcodebuild -version
udid=$(xcrun simctl list devices available -j | python3 -c '
import sys, json
devices=json.load(sys.stdin)["devices"]
for key in sorted(devices,reverse=True):
    if "SimRuntime.iOS-" not in key: continue
    for d in devices[key]:
        if d["name"]=="iPhone 17 Pro":
            print(d["udid"]);sys.exit(0)
sys.exit("no iPhone 17 Pro")')
server=""
cleanup() {
    if [[ -n "$server" ]]; then kill "$server" || true; fi
    rm -f "$RUNNER_TEMP/ios-share-local.json"
    if [[ -d "$build/Journey.xcresult" ]]; then
        xcrun xcresulttool export attachments --path "$build/Journey.xcresult" --output-path "$evidence/attachments" || true
    fi
    group=$(xcrun simctl get_app_container "$udid" com.max1874.ferrydrop group.com.max1874.ferrydrop.share 2>/dev/null || true)
    if [[ -n "$group" && -f "$group/Library/Caches/FerryShare.json" ]]; then
        echo "Confirmed App Group connection metadata"
    else
        echo "App Group connection metadata not observed"
    fi
    app=$(xcrun simctl get_app_container "$udid" com.max1874.ferrydrop app 2>/dev/null || true)
    if [[ -n "$app" && -f "$app/PlugIns/FerryShare.appex/Info.plist" ]]; then
        plutil -extract NSExtension xml1 -o - "$app/PlugIns/FerryShare.appex/Info.plist"
    else
        echo "FerryShare.appex missing from installed app"
    fi
    xcrun simctl spawn "$udid" log show --last 8m --style compact \
        --predicate 'eventMessage CONTAINS[c] "com.max1874.ferrydrop.Share" OR eventMessage CONTAINS[c] "FerryShare.appex"' \
        | grep -iE 'pluginkit|pkd\[|lsd\[|sharekit|extensionkit|activation|extension point|registration|reject|invalid' \
        | tail -45 | cut -c1-380 || true
    xcrun simctl shutdown "$udid" || true
}
trap cleanup EXIT
xcrun simctl bootstatus "$udid" -b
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
xcrun simctl install "$udid" "$sender"

go build -o "$build/ferry" ./cmd/ferry
"$build/ferry" -data-dir "$build/ferry-data" >"$build/server.log" 2>&1 &
server=$!
for i in {1..30}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 "$helper/check.py" seed
cp "$helper/IncomingShareJourney.swift" ios/Ferry/FerryUITests/
set +e
xcodebuild test -project ios/Ferry/Ferry.xcodeproj -scheme Ferry \
  -destination "platform=iOS Simulator,id=$udid" \
  -only-testing:FerryUITests/IncomingShareJourney -parallel-testing-enabled NO \
  -derivedDataPath "$build/derived" -resultBundlePath "$build/Journey.xcresult" \
  >"$build/xcode.log" 2>&1
result=$?
set -e
grep -E 'error:|failed|passed|Executed|SUCCEEDED|Testing started|Activity chooser|FerryDrop|Receipt' "$build/xcode.log" \
  | grep -v -E 'swift-frontend|swiftc|^    cd |^    /|^SwiftCompile |^CompileSwift|^SwiftDriver' | cut -c1-350 | tail -100 > "$evidence/ios.log" || true
cat "$evidence/ios.log"
if [[ "$result" -ne 0 ]]; then
    tail -160 "$build/xcode.log" | cut -c1-380
    exit "$result"
fi
python3 "$helper/check.py" verify | tee -a "$evidence/ios.log"
