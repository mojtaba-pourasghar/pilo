#!/bin/bash
## Q168: the owner's playable build: the debug APK and the web version (both carry the test menu).
##   bash game_v4/tools/build_owner.sh            -> build/negahbanan-debug.apk, build/web/, build/negahbanan-web.zip
## Needs: Godot 4.3 (GODOT=<path> if it is not "godot" on PATH), Java 17+, curl, unzip, zip. The export templates and the
## Android SDK are downloaded the first time (about 1.3 GB). Nothing built is committed (build/ is in .gitignore).
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
SDK="${ANDROID_HOME:-$HOME/android-sdk}"
TPL="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.3.stable"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/godot/editor_settings-4.3.tres"
KEY="$HOME/.android/debug.keystore"
JAVA="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")}"

"$GODOT" --version | grep -q '^4\.3' || { echo "Godot 4.3 is needed"; exit 1; }
if [ ! -f "$TPL/android_debug.apk" ] || [ ! -f "$TPL/web_nothreads_debug.zip" ]; then
	mkdir -p "$TPL"; T="$(mktemp -d)"
	curl -fSL -o "$T/t.tpz" https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz
	unzip -oq -j "$T/t.tpz" templates/version.txt 'templates/android_*.apk' 'templates/web_*.zip' -d "$TPL"; rm -rf "$T"
fi
if [ ! -x "$SDK/platform-tools/adb" ] || [ ! -d "$SDK/build-tools/34.0.0" ]; then
	mkdir -p "$SDK"; curl -fSL -o "$SDK/cl.zip" https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
	unzip -oq "$SDK/cl.zip" -d "$SDK"; rm "$SDK/cl.zip"
	yes | "$SDK/cmdline-tools/bin/sdkmanager" --sdk_root="$SDK" "platform-tools" "build-tools;34.0.0" "platforms;android-34" > /dev/null
fi
[ -f "$KEY" ] || { mkdir -p "$(dirname "$KEY")"; keytool -genkeypair -keystore "$KEY" -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US" 2>/dev/null; }
if [ ! -f "$CFG" ]; then
	mkdir -p "$(dirname "$CFG")"; printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$CFG"
fi
# the Android paths in Godot's editor settings: filled in only where empty or missing (a set-up editor keeps its own)
setting() {
	grep -q "^$1 = \"..*\"" "$CFG" && return 0
	sed -i "\|^$1 = |d" "$CFG"; echo "$1 = \"$2\"" >> "$CFG"
}
setting export/android/java_sdk_path "$JAVA"
setting export/android/android_sdk_path "$SDK"
setting export/android/debug_keystore "$KEY"
setting export/android/debug_keystore_user androiddebugkey
setting export/android/debug_keystore_pass android

mkdir -p "$ROOT/build/web"
cd "$ROOT/game_v4"
"$GODOT" --headless --path . --import > "$ROOT/build/import.log" 2>&1 || true
"$GODOT" --headless --path . --export-debug "Android Debug" "$ROOT/build/negahbanan-debug.apk" > "$ROOT/build/android.log" 2>&1
"$GODOT" --headless --path . --export-debug "Web Debug" "$ROOT/build/web/index.html" > "$ROOT/build/web.log" 2>&1
[ -s "$ROOT/build/negahbanan-debug.apk" ] && [ -s "$ROOT/build/web/index.wasm" ] || { echo "export failed, see build/*.log"; exit 1; }
rm -f "$ROOT/build/negahbanan-web.zip"; (cd "$ROOT/build/web" && zip -qr ../negahbanan-web.zip .)
ls -lh "$ROOT/build/negahbanan-debug.apk" "$ROOT/build/negahbanan-web.zip"
