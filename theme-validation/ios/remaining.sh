#!/usr/bin/env bash
set -euo pipefail
stage=$1
candidate_source=$2
visual_source=$3
base_source=$4
support=$(cd "$(dirname "$0")" && pwd)
output="$RUNNER_TEMP/ferry-ios-theme-evidence"
review="$RUNNER_TEMP/ferry-ios-theme-review"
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
  python3 - "$output" "$candidate_source" "$visual_source" "$base_source" "$support" <<'PY'
import hashlib,json,os,re,sys
from pathlib import Path
out=Path(sys.argv[1])
sources=[]
for label,path,key in [('candidate',sys.argv[2],'FERRY_THEME_CANDIDATE_SHA'),('visual',sys.argv[3],'FERRY_THEME_VISUAL_SHA'),('before',sys.argv[4],'FERRY_THEME_BASE_SHA')]:
    sha=os.environ[key]
    if not re.fullmatch('[0-9a-f]{40}',sha): raise SystemExit('A complete source SHA is required.')
    actual_key={'candidate':'ACTUAL_CANDIDATE_SHA','visual':'ACTUAL_VISUAL_SHA','before':'ACTUAL_BASELINE_SHA'}[label]
    if os.environ.get(actual_key)!=sha: raise SystemExit('Checkout receipt does not match requested '+label+' commit.')
    root=Path(path)
    files=[{'path':str(p.relative_to(root)),'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
           for p in sorted((root/'ios').rglob('*')) if p.is_file()]
    sources.append({'label':label,'commit':sha,'ios_manifest':files})
support=Path(sys.argv[5])
harness=[{'path':p.name,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()} for p in sorted(support.iterdir()) if p.is_file()]
(out/'source-manifests.json').write_text(json.dumps({'sources':sources,'harness':harness,
    'baseline_light_reused_from':'https://github.com/Xalalau/ferry/actions/runs/48673147117',
    'baseline_light_screenshots':13,
    'prior_independent_and_baseline_builds':'https://github.com/Xalalau/ferry/actions/runs/48686787579',
    'baseline_dark_recovered_by':'https://github.com/Xalalau/ferry/actions/runs/48694839959',
    'baseline_dark_screenshots':8,
    'baseline_dark_journey_result':'failed; only the original eight named captures are reused',
    'prior_candidate_partial_run':'https://github.com/Xalalau/ferry/actions/runs/48702262280',
    'prior_candidate_partial_result':'a740 build and three color/probe tests passed; broad UI journey failed in Files after Light/Dark captures; native tint did not use the intended asset.',
    'executed_functional_run':'https://github.com/Xalalau/ferry/actions/runs/48710579911',
    'executed_functional_workflow':'e6a813f13d02d1d7063e94833941b4893a080aaa',
    'executed_functional_source':'96e5f8745dc781f9690f3a78ed626e512b28c50d',
    'harness_build_attempt_run':'https://github.com/Xalalau/ferry/actions/runs/48797184273',
    'harness_build_attempt_source':'b08d98968705ebae18c9348efaa1caf7b98b046a',
    'harness_build_attempt_workflow':'321ac56236cb6768670d4054bb8c6367f7b59bfe',
    'harness_build_attempt_result':'compilation_failed: the external ThemeFinalScreenshots pixel-sampling map/sort expression exceeded the Swift type-checker time budget. No native test methods or visual journeys executed. The next harness uses explicit Double intermediates and a loop with identical sample coordinates, arithmetic and median thresholds; product source is unchanged.',
    'prior_refinement_run':'https://github.com/Xalalau/ferry/actions/runs/48785261834',
    'prior_refinement_source':'d91c1c23d083c00337b069b0a02b194fbb00aa67',
    'prior_refinement_result':'Build, two color tests, one native tag probe and three complete UI journeys passed. Post-run inspection rejected Dark composer appearance: glass, text, Send and focused keyboard remained Light while the canvas was Dark. Its source/artifact and failed visual receipt are retained; it is not final visual acceptance.',
    'pre_refinement_visual_run':'https://github.com/Xalalau/ferry/actions/runs/48724453125',
    'pre_refinement_visual_source':'ca063fef6d2a6c9b5be8bf93788763a8c13a6a58',
    'pre_refinement_visual_result':'Candidate build, native tag probe and two focused capture tests passed. Its verified PNG/JSON artifact preserves the final prior root/modal tint state; it is reused only as visual evidence at that source, not attributed to the new candidate.',
    'prior_visual_run':'https://github.com/Xalalau/ferry/actions/runs/48719557355',
    'prior_visual_result':'Build, one repeated probe, two captures and both transports passed. Send was cyan, but the two Change server Connect controls remained native blue and failed post-run pixel review.',
    'prior_visual_log_sha256':'45647e5eda14f34afd3b3aefacfc23d3fdc5fe00c53d5fcae47255bac8da3dc6',
    'executed_functional_result':'Candidate build, two FerryThemeTests, one tag probe and three original UI journeys passed in the preserved job log. The overall job failed because both artifact uploads could not resolve DNS; its PNG/JSON artifacts are unavailable.',
    'executed_functional_log_sha256':'dd35c7c01405e600ca01fe2e4d1b033fcbaa5be3394de64001a7d66717349bcf',
    'scope':'Final refined themes: two production adaptive-color tests, one native tag-composition probe and three serial UI journeys. The current candidate is built from its exact requested commit. Prior baseline captures keep their source and original outcomes; no baseline is rerendered.',
    'boundary':'serial Simulator/XCTest; no physical-device acceptance'},indent=2)+'\n')
PY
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
  python3 - "$support" "$candidate_source" "$base_source" <<'PY'
from pathlib import Path
import sys
support=Path(sys.argv[1]); source=(support/'ThemeFinalScreenshots.swift').read_text()
for label,path in [('after',sys.argv[2])]:
    (Path(path)/'ios/Ferry/FerryUITests/ThemeFinalScreenshots.swift').write_text(source.replace('__FERRY_THEME_VARIANT__',label))
(Path(sys.argv[2])/'ios/Ferry/FerryTests/ThemeTagRendering.swift').write_text((support/'ThemeTagRendering.swift').read_text())
PY
  (
    cd "$candidate_source"
    go build -o "$RUNNER_TEMP/ferry-theme-server" ./cmd/ferry
  )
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
    if [[ "$label" == *ui-* || "$label" = candidate-colors ]]; then
      mkdir -p "$output/$label-screenshots"
      xcrun xcresulttool export attachments --path "$bundle" --output-path "$output/$label-screenshots" > "$output/$label.export.log" 2>&1
    fi
  fi
  if [[ "$label" == *ui-* || "$label" = candidate-colors ]]; then
    local expected=1
    if test "$label" = candidate-colors; then expected=3; fi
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
  python3 "$support/seed_fixture.py" http://127.0.0.1:42817 "$fixture/seed" | tee "$output/$label-seed.log"
  cp "$fixture/seed/seed.json" "$output/$label-seed.json"
  if xcrun simctl get_app_container "$device" com.max1874.ferrydrop data > /dev/null 2>&1; then
    xcrun simctl uninstall "$device" com.max1874.ferrydrop
  fi
  xcrun simctl install "$device" "$derived/Build/Products/Debug-iphonesimulator/Ferry.app"
  local container
  container=$(xcrun simctl get_app_container "$device" com.max1874.ferrydrop data)
  mkdir -p "$container/Documents"
  cp "$fixture/seed/ios-theme-fixture.txt" "$container/Documents/"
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
  for bundle in "$output"/*ui-*.xcresult "$output"/candidate-colors.xcresult; do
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
  python3 - "$output" "$candidate_source" "$visual_source" "$base_source" <<'PY'
from pathlib import Path
import hashlib,json,sys
out=Path(sys.argv[1]); manifests=json.loads((out/'source-manifests.json').read_text())
roots=dict(zip(('candidate','visual','before'),map(Path,sys.argv[2:])))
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
            named=name.startswith(('before-','after-','tag-pill-native'))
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
candidate_derived="$RUNNER_TEMP/FerryThemeCandidateDerivedData"
case "$stage" in
  candidate-build)
    run_xcode candidate-build build-for-testing -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/candidate-build.xcresult" FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    ;;
  candidate-colors)
    run_xcode candidate-colors test-without-building -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/candidate-colors.xcresult" \
      -only-testing:FerryTests/FerryThemeTests -only-testing:FerryTests/ThemeTagRendering FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    ;;
  candidate-ui)
    start_fixture after "$candidate_derived"
    xcrun simctl ui "$device" appearance light
    run_xcode visual-ui-light-dark test-without-building -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/visual-ui-light-dark.xcresult" \
      -only-testing:FerryUITests/ThemeFinalScreenshots/testCandidateLightAndManualDark FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    xcrun simctl ui "$device" appearance dark
    run_xcode visual-ui-system test-without-building -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/visual-ui-system.xcresult" \
      -only-testing:FerryUITests/ThemeFinalScreenshots/testSystemDarkAndManualLight FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    xcrun simctl ui "$device" increase_contrast enabled
    run_xcode visual-ui-contrast test-without-building -project "$candidate_source/ios/Ferry/Ferry.xcodeproj" "${common[@]}" \
      -derivedDataPath "$candidate_derived" -resultBundlePath "$output/visual-ui-contrast.xcresult" \
      -only-testing:FerryUITests/ThemeFinalScreenshots/testIncreasedContrastDark FERRY_UI_SERVER=http://127.0.0.1:42817 FERRY_UI_PASSWORD=
    ;;
  *) printf 'Unknown stage: %s\n' "$stage" >&2; exit 2 ;;
esac
