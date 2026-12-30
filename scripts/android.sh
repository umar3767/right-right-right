#!/usr/bin/env bash
set -euo pipefail
: "${JAVA_HOME:?}" "${ANDROID_HOME:?}"
test "$(cat RELEASE_VERSION)" = v0.3.0-rc4
root="$HOME/.local/share/godot/export_templates/4.8.stable"
config="$HOME/.config/godot"
mkdir -p "$root" "$config" build
archive="$RUNNER_TEMP/godot.tpz"
curl -fLsS --retry 3 https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz -o "$archive"
echo "b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78  $archive" | sha256sum -c -
unzip -jo "$archive" templates/android_debug.apk templates/android_release.apk templates/windows_release_x86_64.exe templates/windows_release_x86_64_console.exe -d "$root"
key="$RUNNER_TEMP/rrr-debug.keystore"
keytool -genkeypair -keystore "$key" -storepass android -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
cat > "$config/editor_settings-4.8.tres" <<EOF
[gd_resource type="EditorSettings" format=3]
[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/debug_keystore = "$key"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
EOF
export PATH="$ANDROID_HOME/build-tools/36.1.0:$PATH"
apk="$PWD/build/RightRightRight.apk"
godot --headless --path game --export-debug Android "$apk" 2>&1 | tee build/export.log
! grep -E '(SCRIPT ERROR|^ERROR:)' build/export.log || exit 1
apksigner verify --verbose --print-certs "$apk" | tee build/signature.log
grep -Eq '^Verified using v2 scheme .*: true$' build/signature.log
grep -Eq '^Verified using v3 scheme .*: true$' build/signature.log
aapt dump badging "$apk" > build/manifest.txt
grep -Fx "native-code: 'arm64-v8a'" build/manifest.txt
grep -Fx "sdkVersion:'24'" build/manifest.txt
grep -Fx "targetSdkVersion:'36'" build/manifest.txt
grep -F "package: name='games.rrr.right.preview04' versionCode='6' versionName='0.3.0-rc4'" build/manifest.txt
diff -u <(printf "uses-permission: name='android.permission.%s'\n" INTERNET VIBRATE) <(grep '^uses-permission:' build/manifest.txt | LC_ALL=C sort)
godot --headless --path game --export-release Windows "$PWD/build/RightRightRight-04.exe" 2>&1 | tee build/windows.log
! grep -E '(SCRIPT ERROR|^ERROR:)' build/windows.log || exit 1
test "$(head -c 2 build/RightRightRight-04.exe)" = MZ
test "$(tail -c 4 build/RightRightRight-04.exe)" = GDPC
(cd build && sha256sum RightRightRight.apk RightRightRight-04.exe > SHA256SUMS)
