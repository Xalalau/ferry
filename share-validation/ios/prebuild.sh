#!/usr/bin/env bash
set -euo pipefail
umask 077
source "$GITHUB_WORKSPACE/harness/share-validation/ios/select-xcode.sh"
cd "$GITHUB_WORKSPACE/source"
helper="$GITHUB_WORKSPACE/harness/share-validation/ios"
# Build the original extension in its own target. Reduce only the container
# app and test targets in this runner's ephemeral checkout.
(
    cd ios/Ferry
    mv Ferry "$RUNNER_TEMP/full-app"
    mv FerryTests "$RUNNER_TEMP/other-tests"
    mv FerryUITests "$RUNNER_TEMP/other-ui-tests"
    mkdir Ferry FerryTests FerryUITests
    cp -R "$RUNNER_TEMP"/full-app/{Assets.xcassets,Info.plist,Ferry.entitlements,PrivacyInfo.xcprivacy,TransferIO.h} Ferry/
    cp "$RUNNER_TEMP"/full-app/{CredentialStore,DroppedFile,FerryFileLimit,FerryTheme,FileLimitFormat,Fold,ForegroundTransfer,LocalLock,ServerEndpoint,SmallJSON}.swift Ferry/
    cp "$helper/ConnectionFixture.swift" Ferry/
    cp "$RUNNER_TEMP"/other-tests/ShareTests.swift FerryTests/
    cp "$RUNNER_TEMP"/other-ui-tests/Info.plist FerryUITests/
    cp "$helper/IncomingShareJourney.swift" FerryUITests/
)
derived="$RUNNER_TEMP/ShareDerivedData"
xcodebuild build-for-testing -project ios/Ferry/Ferry.xcodeproj -scheme Ferry \
    -destination 'generic/platform=iOS Simulator' -derivedDataPath "$derived" \
    -only-testing:FerryUITests/IncomingShareJourney/testSendReceipt \
    ARCHS=x86_64 ONLY_ACTIVE_ARCH=NO DEBUG_INFORMATION_FORMAT=dwarf \
    COMPILER_INDEX_STORE_ENABLE=NO 2>&1 | awk '
    /^(SwiftCompile|CompileSwift|SwiftDriver|Ld |CodeSign )/ { if (++n%35 == 1) { print "Build step", n, $1; fflush() } }
    /error:|failed|SUCCEEDED|FAILED/ && !/Bearer|Authorization|token|password|secret|swift-frontend|swiftc / {
        print substr($0,1,1800); fflush()
    }'
cd "$derived/Build/Products"
manifests=(*.xctestrun)
[[ ${#manifests[@]} == 1 && -f "${manifests[0]}" ]]
plutil -lint "${manifests[0]}"
test -d Debug-iphonesimulator/Ferry.app/PlugIns/FerryShare.appex
test -d Debug-iphonesimulator/FerryUITests-Runner.app/PlugIns/FerryUITests.xctest
helper="$GITHUB_WORKSPACE/harness/share-validation/ios"
sender="$PWD/ReceiptSender.app"
mkdir -p "$sender"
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
xcrun lipo Debug-iphonesimulator/Ferry.app/PlugIns/FerryShare.appex/FerryShare -verify_arch x86_64
xcrun lipo "$sender/ReceiptSender" -verify_arch x86_64
echo "$ACTUAL" > source.sha
export COPYFILE_DISABLE=1
tar -cf - . | gzip -1 > "$RUNNER_TEMP/sim-build.tar.gz"
ls -lh "$RUNNER_TEMP/sim-build.tar.gz"
