#!/usr/bin/env bash
# Sourced by both macos-26 jobs. Verify the image rather than relying on its default Xcode.
[[ "$(uname -m)" == x86_64 ]]
echo "Runner $RUNNER_NAME, architecture $(uname -m)"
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
xcrun --sdk iphonesimulator --show-sdk-version
