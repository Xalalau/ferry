#!/usr/bin/env bash
set -euo pipefail
stage=$1
candidate_source=$2
role=${FERRY_COMPARISON_ROLE:?}
support=$(cd "$(dirname "$0")" && pwd)
output="$RUNNER_TEMP/ferry-ios-timezones-evidence"
review="$RUNNER_TEMP/ferry-ios-timezones-review"
mkdir -p "$output"
export DEVELOPER_DIR=/Applications/Xcode_26.6.app/Contents/Developer
test -d "$DEVELOPER_DIR"
server_pid=""
stage_exit() {
  local status=$?
  if test -n "$server_pid"; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  printf '%s\n' "$status" > "$output/stage-$stage.exit"
}
trap stage_exit EXIT

if test "$stage" = prepare; then
  python3 - "$output" "$candidate_source" "$support" <<'PY'
import hashlib,json,os,re,sys
from pathlib import Path
out=Path(sys.argv[1]); root=Path(sys.argv[2]); support=Path(sys.argv[3])
role=os.environ['FERRY_COMPARISON_ROLE']; sha=os.environ['FERRY_COMPARISON_SOURCE_SHA']
pins=json.loads((support/'pins.json').read_text())
if role not in pins or sha!=pins[role] or os.environ.get('ACTUAL_SOURCE_SHA')!=sha or os.environ.get('ACTUAL_SERVER_SHA')!=pins['server']:
    raise SystemExit('Checkout receipt differs from the frozen comparison source.')
files=[{'path':str(p.relative_to(root)),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
       for p in sorted((root/'ios').rglob('*')) if p.is_file()]
harness=[{'path':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
         for p in sorted(support.iterdir()) if p.is_file()]
(out/'source-manifests.json').write_text(json.dumps({
    'schema_version':1,'sources':[{'label':role,'commit':sha,
       'repository':'max1874/ferry' if role=='before' else 'Xalalau/ferry','ios_manifest':files}],
    'harness':harness,'feature_source_sha':pins['after'],
    'scope':'Settings-only follow-up: unchanged upstream Before and pinned iOS After are built independently.',
    'previous_runs':pins['previous_runs'], 'unit_methods_executed_this_run':0,
    'server_sha':pins['server'],
    'boundary':'One serial iPhone Simulator, synthetic local fixture, no physical-device acceptance.'
},indent=2)+'\n')
PY
  # Match the observed Xcode UI-test target before booting the Simulator or building Go.
  test "$(uname -m)" = x86_64
  simulator_sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
  simulator_platform=$(xcrun --sdk iphonesimulator --show-sdk-platform-path)
  xcrun --sdk iphonesimulator swiftc -typecheck "$support/TimeZoneScreenshots.swift" \
    -sdk "$simulator_sdk" -target x86_64-apple-ios26.0-simulator -swift-version 6 \
    -F "$simulator_platform/Developer/Library/Frameworks" \
    -I "$simulator_platform/Developer/usr/lib" \
    -module-name FerryUITests -module-alias Testing=_Testing_Unavailable \
    2>&1 | tee "$output/harness-typecheck.log"
  # Resolve/build the fixture before paying for Simulator startup. The official direct
  # fallback applies to proxy transport failures as well as missing modules; go.sum stays enforced.
  (
    cd "${FERRY_SERVER_SOURCE:?}"
    GOPROXY='https://proxy.golang.org|direct' go build -o "$RUNNER_TEMP/ferry-theme-server" ./cmd/ferry
  )
  sw_vers > "$output/runner.txt"
  uname -m >> "$output/runner.txt"
  xcodebuild -version >> "$output/runner.txt"
  xcrun simctl list devices available --json > "$output/devices.json"
  xcrun simctl list runtimes >> "$output/runner.txt"
  python3 - "$output" <<'PY'
from pathlib import Path
import json,sys
out=Path(sys.argv[1]); inventory=json.loads((out/'devices.json').read_text())
runtime='com.apple.CoreSimulator.SimRuntime.iOS-26-5'
choices=[d for d in inventory['devices'].get(runtime,[]) if d.get('isAvailable') and d['name']=='iPhone 17 Pro']
if len(choices)!=1: raise SystemExit('Need exactly one existing iPhone 17 Pro / iOS 26.5.')
device=choices[0]
if any(d['state']=='Booted' and d['udid']!=device['udid'] for ds in inventory['devices'].values() for d in ds):
    raise SystemExit('Another simulator is already booted; do not add machine load.')
(out/'simulator-id').write_text(device['udid'])
(out/'simulator-initial-state').write_text(device['state'])
PY
  device=$(cat "$output/simulator-id")
  if test "$(cat "$output/simulator-initial-state")" != Booted; then xcrun simctl boot "$device"; fi
  xcrun simctl bootstatus "$device" -b
  xcrun simctl ui "$device" appearance > "$output/initial-appearance.txt"
  xcrun simctl ui "$device" increase_contrast > "$output/initial-contrast.txt"
  xcrun simctl ui "$device" content_size > "$output/initial-content-size.txt"
  xcrun simctl ui "$device" appearance light
  xcrun simctl ui "$device" increase_contrast disabled
  xcrun simctl ui "$device" content_size large
  xcrun simctl status_bar "$device" override --time '9:41' --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100
  python3 - "$support" "$candidate_source" "$role" <<'PY'
from pathlib import Path
import sys
support=Path(sys.argv[1]); source=Path(sys.argv[2]); role=sys.argv[3]
harness=(support/'TimeZoneScreenshots.swift').read_text().replace('__FERRY_ROLE__',role)
(source/'ios/Ferry/FerryUITests/TimeZoneScreenshots.swift').write_text(harness)
if role=='after':
    import re,json
    count=sum(len(re.findall(r'\bfunc\s+(test\w+)\s*\(',path.read_text())) for path in (source/'ios/Ferry/FerryTests').glob('*.swift'))
    wanted=json.loads((support/'pins.json').read_text())['unit_methods']
    if count!=wanted: raise SystemExit(f'Expected {wanted} unit methods; source has {count}.')
PY
  exit 0
fi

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
  if [[ "$label" == *ui-* || "$label" = candidate-unit ]]; then
    local expected=1
    if test "$label" = candidate-unit; then expected=$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["unit_methods"])' "$support/pins.json"); fi
    set +e
    python3 - "$output" "$label" "$expected" "$result" <<'PY'
from pathlib import Path
import json,sys
root=Path(sys.argv[1]); label=sys.argv[2]; expected=int(sys.argv[3]); status=int(sys.argv[4])
path=root/(label+'.summary.json')
try: summary=json.loads(path.read_text())
except (OSError,ValueError): summary={}
observed={key:summary.get(key) for key in ['result','totalTestCount','passedTests','failedTests','skippedTests','expectedFailures']}
valid=(status==0 and observed=={'result':'Passed','totalTestCount':expected,'passedTests':expected,
                              'failedTests':0,'skippedTests':0,'expectedFailures':0})
(root/(label+'.test-count.json')).write_text(json.dumps({'expected':expected,'xcode_exit':status,
    'observed':observed,'passed':valid},indent=2)+'\n')
if not valid: raise SystemExit('The selected XCTest count/result did not match the expected gate.')
PY
    local count_result=$?
    set -e
    if test "$result" = 0 && test "$count_result" != 0; then result=$count_result; fi
  fi
  return "$result"
}

start_fixture() {
  local label=$1
  local derived=$2
  if test -n "$server_pid"; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
    server_pid=""
  fi
  local fixture="$RUNNER_TEMP/ferry-theme-$label"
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
else: raise SystemExit('The disposable server did not bind its own loopback port.')
PY
  python3 "$support/seed_fixture.py" http://127.0.0.1:42817 "$fixture/seed" "$fixture/data/ferry.db" | tee "$output/$label-seed.log"
  cp "$fixture/seed/seed.json" "$output/$label-seed.json"
  if xcrun simctl get_app_container "$device" com.max1874.ferrydrop data > /dev/null 2>&1; then
    xcrun simctl uninstall "$device" com.max1874.ferrydrop
  fi
  xcrun simctl install "$device" "$derived/Build/Products/Debug-iphonesimulator/Ferry.app"

}

if test "$stage" = finalize; then
  if test -f "$output/simulator-id"; then
    device=$(cat "$output/simulator-id")
    if test -f "$output/initial-appearance.txt"; then
      initial=$(cat "$output/initial-appearance.txt")
      case "$initial" in light|dark) xcrun simctl ui "$device" appearance "$initial" > "$output/appearance-cleanup.log" 2>&1 || true ;; esac
    fi
    if test -f "$output/initial-contrast.txt"; then
      initial=$(cat "$output/initial-contrast.txt")
      case "$initial" in enabled|disabled) xcrun simctl ui "$device" increase_contrast "$initial" > "$output/contrast-cleanup.log" 2>&1 || true ;; esac
    fi
    if test -f "$output/initial-content-size.txt"; then
      initial=$(cat "$output/initial-content-size.txt")
      xcrun simctl ui "$device" content_size "$initial" > "$output/content-size-cleanup.log" 2>&1 || true
    fi
    xcrun simctl status_bar "$device" clear > "$output/status-bar-cleanup.log" 2>&1 || true
    if test "$(cat "$output/simulator-initial-state")" != Booted; then xcrun simctl shutdown "$device" > "$output/simulator-cleanup.log" 2>&1 || true; fi
  fi
  # A hard step deadline can stop run_xcode before it exports existing attachments.
  # Recover readable results here; this performs no Simulator/build/test action.
  for bundle in "$output"/*ui-*.xcresult "$output"/candidate-unit.xcresult; do
    test -d "$bundle" || continue
    label=$(basename "$bundle" .xcresult)
    if ! test -s "$output/$label.summary.json"; then
      xcrun xcresulttool get test-results summary --path "$bundle" > "$output/$label.summary.json" 2> "$output/$label.summary-error.txt" || true
    fi
    if ! test -s "$output/$label-screenshots/manifest.json"; then
      mkdir -p "$output/$label-screenshots"
      xcrun xcresulttool export attachments --path "$bundle" --output-path "$output/$label-screenshots" > "$output/$label.finalize-export.log" 2>&1 || true
    fi
  done
  python3 - "$output" "$candidate_source" "$role" <<'PY'
from pathlib import Path
import hashlib,json,sys
out=Path(sys.argv[1]); manifests=json.loads((out/'source-manifests.json').read_text())
roots={sys.argv[3]:Path(sys.argv[2])}
failures=[]
for source in manifests['sources']:
    root=roots[source['label']]
    for entry in source['ios_manifest']:
        path=root/entry['path']
        if not path.is_file() or hashlib.sha256(path.read_bytes()).hexdigest()!=entry['sha256']:
            failures.append(source['label']+'/'+entry['path'])
(out/'source-integrity.json').write_text(json.dumps({'passed':not failures,'changed_original_files':failures},indent=2)+'\n')
if failures: raise SystemExit('Original iOS source changed during validation.')
PY
  python3 - "$output" "$review" <<'PY'
from pathlib import Path
import hashlib,json,shutil,sys
root=Path(sys.argv[1]); review=Path(sys.argv[2]); review.mkdir(exist_ok=True)
def digest(p):
    h=hashlib.sha256()
    with p.open('rb') as f:
        while part:=f.read(262144):h.update(part)
    return h.hexdigest()
native=[p for p in sorted(root.rglob('*')) if p.is_file() and any(part.endswith('.xcresult') for part in p.relative_to(root).parts)]
native_hashes=''.join(digest(p)+'  '+str(p.relative_to(root))+'\n' for p in native)
(root/'XCRESULT_SHA256SUMS').write_text(native_hashes)
raw=[p for p in sorted(root.rglob('*')) if p.is_file() and p.name!='SHA256SUMS']
(root/'SHA256SUMS').write_text(''.join(digest(p)+'  '+str(p.relative_to(root))+'\n' for p in raw))
for p in root.iterdir():
    if p.is_file() and p.name!='SHA256SUMS': shutil.copy2(p,review/p.name)
retained=[]
for source in sorted(root.glob('*-screenshots')):
    target=review/source.name;target.mkdir(exist_ok=True)
    manifest=source/'manifest.json'
    if not manifest.exists():continue
    shutil.copy2(manifest,target/'export-manifest-all.json')
    for test in json.loads(manifest.read_text()):
        for entry in test.get('attachments',[]):
            file=source/entry['exportedFileName']; name=entry['suggestedHumanReadableName']
            named=name.startswith(('before-','after-'))
            if named or file.suffix=='.txt':
                shutil.copy2(file,target/file.name)
                retained.append(dict(entry,path=str((target/file.name).relative_to(review)),sha256=digest(file)))
(review/'selected-attachments.json').write_text(json.dumps({'attachments':retained,
    'full_results_artifact':None,'note':'Raw xcresults remain runner-local. Only the allowlisted synthetic PNG/JSON recovery bundle is transported, with whole-archive and per-file verification.'},indent=2)+'\n')
(review/'full-xcresult-SHA256SUMS').write_text(native_hashes)
files=[p for p in sorted(review.rglob('*')) if p.is_file() and p.name!='SHA256SUMS']
(review/'SHA256SUMS').write_text(''.join(digest(p)+'  '+str(p.relative_to(review))+'\n' for p in files))
PY
  exit 0
fi

device=$(cat "$output/simulator-id")
destination="platform=iOS Simulator,id=$device"
common=(-scheme Ferry -destination "$destination" -destination-timeout 60 -parallel-testing-enabled NO -maximum-concurrent-test-simulator-destinations 1)
candidate_derived="$RUNNER_TEMP/FerryTimeZoneDerivedData"
case "$stage" in
  candidate-build)
    run_xcode candidate-build build-for-testing -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/candidate-build.xcresult" FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    ;;
  candidate-unit)
    test "$role" = after
    run_xcode candidate-unit test-without-building -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/candidate-unit.xcresult" \
      -only-testing:FerryTests FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    ;;
  candidate-ui)
    case "${FERRY_COMPARISON_APPEARANCE:-both}" in
      both) modes=(light dark) ;;
      light|dark) modes=("$FERRY_COMPARISON_APPEARANCE") ;;
      *) printf 'Unknown capture appearance: %s\n' "$FERRY_COMPARISON_APPEARANCE" >&2; exit 2 ;;
    esac
    ui_result=0
    for mode in "${modes[@]}"; do
      # Only this external process runs with the parent's errexit suspended.
      # Each invocation starts a fresh bash with its own set -euo pipefail and EXIT cleanup.
      set +e
      bash "$support/run.sh" "candidate-ui-$mode" "$candidate_source"
      invocation_result=$?
      set -e
      printf 'UI invocation %s exited %s\n' "$mode" "$invocation_result"
      if test "$invocation_result" != 0 && test "$ui_result" = 0; then ui_result=$invocation_result; fi
    done
    exit "$ui_result"
    ;;
  candidate-ui-light|candidate-ui-dark)
    mode=${stage#candidate-ui-}
    appearance=$mode
    case "$mode" in
      light) method=testLightTimeZones ;;
      dark) method=testDarkTimeZones ;;
    esac
    start_fixture "$role-$mode" "$candidate_derived"
    xcrun simctl ui "$device" appearance "$appearance"
    run_xcode "results-ui-$mode" test-without-building -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/results-ui-$mode.xcresult" \
      "-only-testing:FerryUITests/TimeZoneScreenshots/$method" FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    python3 - "$RUNNER_TEMP/ferry-theme-$role-$mode/data/ferry.db" "$output/$role-$mode-seed.json" "$output/$role-$mode-utc-after.json" <<'PY'
import json,sqlite3,sys
seed=json.load(open(sys.argv[2]))
with sqlite3.connect(sys.argv[1]) as db:
    observed={row[0]:row[1] for row in db.execute("SELECT id,created_at FROM messages")}
passed=all(observed.get(row["id"])==row["created_at"] for row in seed["messages"])
json.dump({"passed":passed,"fixture_sha256":seed["fixture_sha256"],"messages":[{"id":row["id"],"created_at":observed.get(row["id"])} for row in seed["messages"]]},open(sys.argv[3],"w"),indent=2)
if not passed:raise SystemExit("A display change rewrote a UTC source timestamp.")
PY
    ;;
  *) printf 'Unknown stage: %s\n' "$stage" >&2; exit 2 ;;
esac
