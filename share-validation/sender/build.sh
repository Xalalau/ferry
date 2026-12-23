#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
sdk="${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK}"
platform="$sdk/platforms/android-37.0/android.jar"
[[ -e "$platform" ]] || platform="$sdk/platforms/android-37/android.jar"
tools="$sdk/build-tools/37.0.0"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir "$work/classes"
javac --release 17 -cp "$platform" -d "$work/classes" SendActivity.java FixtureProvider.java
"$tools/d8" --min-api 26 --lib "$platform" --output "$work" "$work"/classes/test/share/*.class
"$tools/aapt2" link -I "$platform" --manifest AndroidManifest.xml -A assets -o "$work/raw.apk"
zip -qj "$work/raw.apk" "$work/classes.dex"
"$tools/zipalign" 4 "$work/raw.apk" "$work/aligned.apk"

# Sign only this disposable sender. Never read the app's signing material.
export SENDER_PASS
SENDER_PASS=$(head -c 24 /dev/urandom | base64)
keytool -genkeypair -keystore "$work/test.p12" -storetype PKCS12 -storepass:env SENDER_PASS \
    -alias sender -keyalg RSA -keysize 2048 -validity 2 -dname "CN=Ferry CI sender"
"$tools/apksigner" sign --ks "$work/test.p12" --ks-pass env:SENDER_PASS \
    --out "$work/sender.apk" "$work/aligned.apk"
unset SENDER_PASS
"$tools/apksigner" verify "$work/sender.apk"
for fixture in assets/Receipt.pdf assets/Photo.png; do
    unzip -p "$work/sender.apk" "$fixture" | cmp - "$fixture"
done
if [[ ${1:-} != --build-only ]]; then
    "$sdk/platform-tools/adb" install "$work/sender.apk"
fi
