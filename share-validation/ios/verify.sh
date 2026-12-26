#!/usr/bin/env bash
set -euo pipefail
umask 077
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
until = time.monotonic() + 420
required = {'server': ['ferry', 'server.sha'], 'sim-build': ['sim-build.tar.gz']}
while required and time.monotonic() < until:
    data = json.loads(fetch('/runs/' + os.environ['GITHUB_RUN_ID'] + '/artifacts'))
    for artifact in data['artifacts']:
        name = artifact['name']
        if name not in required or artifact['expired']:
            continue
        payload = fetch(f"/artifacts/{artifact['id']}/zip")
        if 'sha256:' + hashlib.sha256(payload).hexdigest() != artifact['digest']:
            sys.exit('Artifact digest mismatch')
        with zipfile.ZipFile(io.BytesIO(payload)) as archive:
            for filename in required.pop(name):
                Path(filename).write_bytes(archive.read(filename))
        print('Verified artifact', name, artifact['digest'])
    if required:
        time.sleep(5)
if required:
    sys.exit('Missing builds: ' + ', '.join(required))
PY_FETCH
download=$!
unset GH_TOKEN
source "$helper/select-xcode.sh"
udid=$(xcrun simctl list devices available -j | python3 -c '
import sys, json, re
devices=json.load(sys.stdin)["devices"]
available=[(tuple(map(int,key.split("iOS-")[-1].split("-"))),d["name"],d["udid"])
           for key in devices if "SimRuntime.iOS-26-" in key
           for d in devices[key] if re.fullmatch(r"iPhone (?:\d+ Pro|\d+e)",d["name"])]
if not available: sys.exit("No available iPhone Pro running iOS 26")
runtime, name, udid=max(available, key=lambda item: (item[0], item[1].endswith("e"), item[1]))
print(name, runtime, file=sys.stderr)
print(udid)')

echo "Booting simulator and preparing the downloaded products"
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" > "$build/boot.log" &
boot=$!
wait "$download"
download=""
tar xzf sim-build.tar.gz
[[ "$(cat source.sha)" == "$EXPECTED" && "$(cat server.sha)" == "$EXPECTED" ]]
echo "Testing $EXPECTED"
chmod +x ./ferry
xcrun lipo ./ferry -verify_arch x86_64
./ferry -data-dir "$build/ferry-data" >"$build/server.log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; rm -f "$RUNNER_TEMP/ios-share-local.json"' EXIT
cmp ReceiptSender.app/Receipt.pdf "$helper/../sender/assets/Receipt.pdf"
echo "Installing ReceiptSender"
xcrun simctl install "$udid" ReceiptSender.app
for i in {1..30}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 "$helper/check.py" seed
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
for i in range(4800):
    counts=(sum(1 for p in root.glob('*/Receipt.pdf') if p.is_file()),
            sum(1 for p in root.glob('TemporaryItems/*/Receipt.pdf') if p.is_file()))
    if counts != old:
        print('Sender source and system-staged PDF counts:', *counts)
        old=counts
    time.sleep(0.1)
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
