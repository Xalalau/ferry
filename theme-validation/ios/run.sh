#!/usr/bin/env bash
set -euo pipefail
head_source=$1
base_source=$2
support=$(cd "$(dirname "$0")" && pwd)
output="$RUNNER_TEMP/ferry-ios-theme-evidence"
mkdir -p "$output"
export DEVELOPER_DIR=/Applications/Xcode_26.6.app/Contents/Developer
test -d "$DEVELOPER_DIR"
case "$FERRY_THEME_HEAD_SHA:$FERRY_THEME_BASE_SHA" in *[!0-9a-f:]* ) exit 2 ;; esac
test "$(printf %s "$FERRY_THEME_HEAD_SHA" | wc -c | tr -d ' ')" = 40
test "$(printf %s "$FERRY_THEME_BASE_SHA" | wc -c | tr -d ' ')" = 40

sw_vers > "$output/runner.txt"
uname -m >> "$output/runner.txt"
xcodebuild -version >> "$output/runner.txt"
xcrun simctl list devices available --json > "$output/devices.json"
xcrun simctl list runtimes >> "$output/runner.txt"
python3 - "$output" "$head_source" "$base_source" <<'PY'
import hashlib,json,os,sys
from pathlib import Path
out=Path(sys.argv[1])
inventory=json.loads((out/'devices.json').read_text())
runtime='com.apple.CoreSimulator.SimRuntime.iOS-26-5'
choices=[d for d in inventory['devices'].get(runtime,[]) if d.get('isAvailable') and d['name']=='iPhone 17 Pro']
if len(choices)!=1: raise SystemExit('Need exactly one existing iPhone 17 Pro / iOS 26.5.')
device=choices[0]
other=[d for ds in inventory['devices'].values() for d in ds if d['state']=='Booted' and d['udid']!=device['udid']]
if other: raise SystemExit('Another simulator is already booted; do not add machine load.')
(out/'simulator-id').write_text(device['udid'])
(out/'simulator-initial-state').write_text(device['state'])
record={'device':device,'runtime':runtime,'sources':[],'validation':'serial Simulator and XCTest; no physical-device acceptance'}
for label,path,sha in [('after',sys.argv[2],os.environ['FERRY_THEME_HEAD_SHA']),('before',sys.argv[3],os.environ['FERRY_THEME_BASE_SHA'])]:
    root=Path(path)
    files=[{'path':str(p.relative_to(root)), 'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
           for p in sorted((root/'ios').rglob('*')) if p.is_file()]
    record['sources'].append({'label':label,'commit':sha,'ios_manifest':files})
(out/'source-manifests.json').write_text(json.dumps(record,indent=2)+'\n')
PY
device=$(cat "$output/simulator-id")
initial_state=$(cat "$output/simulator-initial-state")
destination="platform=iOS Simulator,id=$device"
server_pid=""
cleanup() {
  status=$?
  if test -n "$server_pid"; then kill "$server_pid" 2>/dev/null || true; wait "$server_pid" 2>/dev/null || true; fi
  xcrun simctl status_bar "$device" clear > "$output/status-bar-cleanup.log" 2>&1 || true
  if test "$initial_state" != Booted; then xcrun simctl shutdown "$device" > "$output/simulator-cleanup.log" 2>&1 || true; fi
  python3 - "$output" "$status" <<'PY'
import hashlib,json,sys
from pathlib import Path
root=Path(sys.argv[1])
(root/'exit-status.json').write_text(json.dumps({'exit_code':int(sys.argv[2])})+'\n')
files=[p for p in sorted(root.rglob('*')) if p.is_file() and p.name!='SHA256SUMS']
(root/'SHA256SUMS').write_text(''.join(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+str(p.relative_to(root))+'\n' for p in files))
PY
}
trap cleanup EXIT
if test "$initial_state" != Booted; then xcrun simctl boot "$device"; fi
xcrun simctl bootstatus "$device" -b
xcrun simctl ui "$device" appearance light
xcrun simctl ui "$device" help > "$output/simulator-ui-help.txt" 2>&1 || true
xcrun simctl status_bar "$device" override --time '9:41' --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100

# Source manifests above precede harness injection. The same external XCUI source drives both app builds.
for label in after before; do
  if test "$label" = after; then source="$head_source"; else source="$base_source"; fi
  python3 - "$support/ThemeScreenshots.swift" "$source/ios/Ferry/FerryUITests/ThemeScreenshots.swift" "$label" <<'PY'
from pathlib import Path
import sys
Path(sys.argv[2]).write_text(Path(sys.argv[1]).read_text().replace('__FERRY_THEME_VARIANT__',sys.argv[3]))
PY
done
(
  cd "$head_source"
  go build -o "$RUNNER_TEMP/ferry-theme-server" ./cmd/ferry
)
common=(-scheme Ferry -destination "$destination" -destination-timeout 60 -parallel-testing-enabled NO -maximum-concurrent-test-simulator-destinations 1)
after_derived="$RUNNER_TEMP/FerryThemeAfterDerivedData"
before_derived="$RUNNER_TEMP/FerryThemeBeforeDerivedData"

run_xcode() {
  local label=$1
  shift
  set +e
  xcodebuild "$@" 2>&1 | tee "$output/$label.log"
  local result=${PIPESTATUS[0]}
  set -e
  printf '%s\n' "$result" > "$output/$label.exit"
  local bundle="$output/$label.xcresult"
  if test -d "$bundle"; then
    xcrun xcresulttool get test-results summary --path "$bundle" > "$output/$label.summary.json" 2> "$output/$label.summary-error.txt" || true
    if [[ "$label" == *ui-* ]]; then
      mkdir -p "$output/$label-screenshots"
      xcrun xcresulttool export attachments --path "$bundle" --output-path "$output/$label-screenshots" > "$output/$label.export.log" 2>&1
    fi
  fi
  return "$result"
}

# Compile and run the changed source first, then reuse its build for captures. No clean or parallel build.
run_xcode after-build build-for-testing -project "$head_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
  -derivedDataPath "$after_derived" -resultBundlePath "$output/after-build.xcresult" \
  FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
run_xcode after-unit test-without-building -project "$head_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
  -derivedDataPath "$after_derived" -resultBundlePath "$output/after-unit.xcresult" -only-testing:FerryTests \
  FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
run_xcode before-build build-for-testing -project "$base_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
  -derivedDataPath "$before_derived" -resultBundlePath "$output/before-build.xcresult" \
  FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=

for label in before after; do
  if test "$label" = after; then source="$head_source"; derived="$after_derived"; else source="$base_source"; derived="$before_derived"; fi
  fixture="$RUNNER_TEMP/ferry-theme-$label"
  mkdir -p "$fixture"
  "$RUNNER_TEMP/ferry-theme-server" -listen 127.0.0.1:42817 -data-dir "$fixture/data" > "$output/$label-server.log" 2>&1 &
  server_pid=$!
  python3 - "$output/$label-server.log" "$server_pid" <<'PY'
from pathlib import Path
import os,sys,time
log=Path(sys.argv[1])
for attempt in range(100):
    os.kill(int(sys.argv[2]),0)
    if log.exists() and 'listening on 127.0.0.1:42817' in log.read_text(): break
    time.sleep(.1)
else: raise SystemExit('Our disposable server did not bind its loopback port.')
PY
  python3 "$support/seed_fixture.py" http://127.0.0.1:42817 "$fixture/seed" | tee "$output/$label-seed.log"
  cp "$fixture/seed/seed.json" "$output/$label-seed.json"
  if xcrun simctl get_app_container "$device" com.max1874.ferrydrop data > /dev/null 2>&1; then
    xcrun simctl uninstall "$device" com.max1874.ferrydrop
  fi
  xcrun simctl install "$device" "$derived/Build/Products/Debug-iphonesimulator/Ferry.app"
  container=$(xcrun simctl get_app_container "$device" com.max1874.ferrydrop data)
  mkdir -p "$container/Documents"
  cp "$fixture/seed/ios-theme-fixture.txt" "$container/Documents/"
  xcrun simctl ui "$device" appearance light
  run_xcode "$label-ui-light" test-without-building -project "$source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
    -derivedDataPath "$derived" -resultBundlePath "$output/$label-ui-light.xcresult" \
    -only-testing:FerryUITests/ThemeScreenshots/testLightAndManualDark \
    FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
  xcrun simctl ui "$device" appearance dark
  run_xcode "$label-ui-dark" test-without-building -project "$source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
    -derivedDataPath "$derived" -resultBundlePath "$output/$label-ui-dark.xcresult" \
    -only-testing:FerryUITests/ThemeScreenshots/testSystemDarkAndManualLight \
    FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
  kill "$server_pid"
  wait "$server_pid"
  server_pid=""
done
