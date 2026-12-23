#!/usr/bin/env bash
set -euo pipefail
mkdir -p /tmp/share-evidence
emu="$ANDROID_HOME/emulator/emulator"
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules
sudo udevadm control --reload-rules
sudo udevadm trigger --name-match=kvm
api="${EMULATOR_API:-35}"
[[ "$api" == 30 || "$api" == 35 ]]
image="system-images;android-$api;google_apis;x86_64"
sdkmanager 'emulator' "$image"
export ANDROID_USER_HOME="$RUNNER_TEMP/android-user"
export ANDROID_AVD_HOME="$ANDROID_USER_HOME/avd"
mkdir -p "$ANDROID_AVD_HOME"
adb start-server
echo no | avdmanager create avd -n sharetest -k "$image" -d pixel_6
"$emu" -list-avds | grep -Fx sharetest
"$emu" -avd sharetest -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader -cores 2 -memory 2560 >/tmp/emulator.log 2>&1 &
emulator=$!
trap 'kill "$emulator" 2>/dev/null || true' EXIT
timeout 90 adb wait-for-device
cd "$GITHUB_WORKSPACE/source"
go build -o /tmp/ferry ./cmd/ferry
if [[ -n "${RELEASE_RUN:-}" ]]; then
    cd "$GITHUB_WORKSPACE/release"
    sha256sum -c SHA256SUMS
    apks=("$PWD"/*.apk)
    [[ ${#apks[@]} == 1 ]]
    apk="${apks[0]}"
    "$ANDROID_HOME/build-tools/37.0.0/apksigner" verify --print-certs "$apk" \
      | grep -F 'certificate SHA-256 digest: 49f3eb62920f72a4cedab43d355baf21f26abb1bc733cb13073c83c58186d6d7'
    sha256sum "$apk"
else
    (cd android && ./gradlew :app:assembleDebug --no-daemon --max-workers=2)
    apk="$GITHUB_WORKSPACE/source/android/app/build/outputs/apk/debug/app-debug.apk"
fi
cd "$GITHUB_WORKSPACE/harness/share-validation"
for i in {1..100}; do [[ $(adb shell getprop sys.boot_completed | tr -d '\r') == 1 ]] && break; sleep 2; done
adb shell input keyevent 82
for key in window_animation_scale transition_animation_scale animator_duration_scale; do adb shell settings put global "$key" 0; done
adb install "$apk"
(cd sender && bash build.sh)
/tmp/ferry -data-dir /tmp/ferry-share-data >/tmp/server.log 2>&1 &
server=$!
trap 'timeout 5 adb logcat -d -s AndroidRuntime:E | tail -50 || true; kill "$emulator" "$server" 2>/dev/null || true' EXIT
for i in {1..20}; do curl -fsS http://127.0.0.1:8080/ -o /dev/null && break; sleep 1; done
python3 -u journey.py 2>&1 | tee /tmp/share-evidence/android.log
