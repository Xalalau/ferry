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
# Start a single background downloader before the simulator puts pressure on
# the host. Only this process gets a read token, never Xcode, iOS or Ferry.
python3 -u - <<'PY_FETCH' &
import hashlib, io, json, os, ssl, sys, time, urllib.request, zipfile
from pathlib import Path
root = f"https://api.github.com/repos/{os.environ['GITHUB_REPOSITORY']}/actions"
context = ssl.create_default_context()
if Path('/etc/ssl/cert.pem').is_file():
    context.load_verify_locations('/etc/ssl/cert.pem')
def fetch(path):
    req = urllib.request.Request(root + path)
    req.add_unredirected_header('Authorization', 'Bearer ' + os.environ['GH_TOKEN'])
    try:
        with urllib.request.urlopen(req, timeout=40, context=context) as res:
            return res.read()
    except OSError as exc:
        sys.exit(f"Artifact access failed ({type(exc).__name__}, HTTP {getattr(exc, 'code', 'unknown')})")
until = time.monotonic() + 555
while time.monotonic() < until:
    data = json.loads(fetch('/runs/' + os.environ['GITHUB_RUN_ID'] + '/artifacts'))
    match = [a for a in data['artifacts'] if a['name'] == 'sim-build' and not a['expired']]
    if not match:
        time.sleep(10)
        continue
    artifact, = match
    payload = fetch(f"/artifacts/{artifact['id']}/zip")
    if 'sha256:' + hashlib.sha256(payload).hexdigest() != artifact['digest']:
        sys.exit('Artifact digest mismatch')
    with zipfile.ZipFile(io.BytesIO(payload)) as archive:
        Path('sim-build.tar.gz').write_bytes(archive.read('sim-build.tar.gz'))
    print('Verified simulator build artifact', artifact['digest'])
    break
else:
    sys.exit('Pinned build was not published before the deadline')
PY_FETCH
download=$!
unset GH_TOKEN
chmod +x "$RUNNER_TEMP/ferry"
"$RUNNER_TEMP/ferry" -data-dir "$build/ferry-data" >"$build/server.log" 2>&1 &
server=$!
trap 'kill "$server" "$download" 2>/dev/null || true; rm -f "$RUNNER_TEMP/ios-share-local.json"' EXIT
for i in {1..30}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 "$helper/check.py" seed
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
wait "$download"
download=""
tar xzf sim-build.tar.gz
[[ "$(cat source.sha)" == "$EXPECTED" ]]
echo "Testing $EXPECTED"
cmp ReceiptSender.app/Receipt.pdf "$helper/../sender/assets/Receipt.pdf"
echo "Installing ReceiptSender"
xcrun simctl install "$udid" ReceiptSender.app
manifest=(*.xctestrun)
wait "$boot" || { tail -10 "$build/boot.log"; exit 1; }
echo "Run direct file provider share in iOS"
# Never print URLs, paths, payloads or credentials from the simulator logs.
xcrun simctl spawn "$udid" log stream --style compact --predicate 'process == "FerryShare" AND subsystem == "com.apple.foundation.NSItemProvider"' 2>/dev/null | awk '
    /Cannot copy file at URL/ { print "Provider could not copy the source file"; fflush() }
    /Cannot create a temporary file/ { print "Provider could not create temporary storage"; fflush() }
    /NSItemProviderErrorDomain Code=-1000/ { print "Provider reported item unavailable"; fflush() }
' &
diagnostics=$!

status=0
xcodebuild test-without-building -xctestrun "${manifest[0]}" -destination "platform=iOS Simulator,id=$udid" \
  -only-testing:FerryUITests/IncomingShareJourney/testSendReceipt -parallel-testing-enabled NO \
  -resultBundlePath "$build/Journey.xcresult" 2>&1 | tee "$build/result.log" | awk '
  /Test Suite |Test Case |Testing started|error:|SHARE_UI|SUCCEEDED|Cannot create a temporary file|test failure|Launch .*Ferry|Tap .*Ferry|Waiting .*exist|Receipt delivered/ &&
    !/Bearer|Authorization|password|token|secret/ { print substr($0,1,320); fflush() }' || status=$?
kill "$diagnostics" 2>/dev/null || true
python3 "$helper/check.py" verify
exit "$status"
