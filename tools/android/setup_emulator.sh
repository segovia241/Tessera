#!/bin/sh
# Sets up what Tessera needs to run a game on an Android emulator, without root (Java comes from
# pacman first: sudo pacman -S --needed jdk17-openjdk):
#   tools/android/setup_emulator.sh
# - Android command-line tools, platform-tools, build-tools, platform 35, the emulator and an x86_64
#   system image in ~/Android/Sdk (you accept Google's licenses when sdkmanager asks);
# - an emulator (AVD) "tessera" of 2 GB RAM;
# - the debug keystore ~/.android/debug.keystore;
# - Godot's export templates for this Godot version;
# - Godot's editor settings pointing at the SDK, Java and the keystore.
# Then: tools/android/run_emulator.sh starts the emulator.
set -e

SDK="$HOME/Android/Sdk"
TOOLS_ZIP="commandlinetools-linux-13114758_latest.zip"
GODOT_VERSION="$(godot --version | sed -E 's/^([0-9]+\.[0-9]+(\.[0-9]+)?)\.([a-z0-9]+).*/\1.\3/')"
GODOT_TAG="$(echo "$GODOT_VERSION" | sed -E 's/\.([a-z0-9]+)$/-\1/')"
IMAGE="system-images;android-35;google_apis;x86_64"

if ! command -v java >/dev/null 2>&1; then
	echo "Java is missing: sudo pacman -S --needed jdk17-openjdk (then run this again)"
	exit 1
fi
JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")"

mkdir -p "$SDK/cmdline-tools"
if [ ! -x "$SDK/cmdline-tools/latest/bin/sdkmanager" ]; then
	echo "== Android command-line tools"
	tmp="$(mktemp -d)"
	curl -L -o "$tmp/tools.zip" "https://dl.google.com/android/repository/$TOOLS_ZIP"
	unzip -q "$tmp/tools.zip" -d "$tmp"
	rm -rf "$SDK/cmdline-tools/latest"
	mv "$tmp/cmdline-tools" "$SDK/cmdline-tools/latest"
	rm -rf "$tmp"
fi
SDKMANAGER="$SDK/cmdline-tools/latest/bin/sdkmanager"
AVDMANAGER="$SDK/cmdline-tools/latest/bin/avdmanager"

echo "== Licenses (read and accept)"
"$SDKMANAGER" --sdk_root="$SDK" --licenses
echo "== SDK packages"
"$SDKMANAGER" --sdk_root="$SDK" "platform-tools" "platforms;android-35" "build-tools;35.0.0" "emulator" "$IMAGE"

if ! "$SDK/emulator/emulator" -list-avds | grep -qx tessera; then
	echo "== Emulator 'tessera'"
	echo no | "$AVDMANAGER" create avd -n tessera -k "$IMAGE" -d pixel_5
	cfg="$HOME/.android/avd/tessera.avd/config.ini"
	sed -i 's/^hw.ramSize=.*/hw.ramSize=2048/' "$cfg"
	grep -q '^hw.ramSize' "$cfg" || echo "hw.ramSize=2048" >> "$cfg"
	sed -i 's/^hw.gpu.enabled=.*/hw.gpu.enabled=yes/' "$cfg"
	grep -q '^hw.gpu.mode' "$cfg" || echo "hw.gpu.mode=host" >> "$cfg"
	grep -q '^hw.keyboard' "$cfg" && sed -i 's/^hw.keyboard=.*/hw.keyboard=yes/' "$cfg" || echo "hw.keyboard=yes" >> "$cfg"
fi

mkdir -p "$HOME/.android"
if [ ! -f "$HOME/.android/debug.keystore" ]; then
	echo "== Debug keystore"
	keytool -genkeypair -v -keystore "$HOME/.android/debug.keystore" -storepass android -alias androiddebugkey \
		-keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
fi

TEMPLATES="$HOME/.local/share/godot/export_templates/$GODOT_VERSION"
if [ ! -f "$TEMPLATES/android_debug.apk" ]; then
	echo "== Godot $GODOT_VERSION export templates"
	tmp="$(mktemp -d)"
	curl -L -o "$tmp/templates.tpz" "https://github.com/godotengine/godot/releases/download/$GODOT_TAG/Godot_v${GODOT_TAG}_export_templates.tpz"
	unzip -q "$tmp/templates.tpz" -d "$tmp"
	mkdir -p "$TEMPLATES"
	cp -r "$tmp/templates/." "$TEMPLATES/"
	rm -rf "$tmp"
fi

echo "== Godot editor settings"
SETTINGS="$(ls -1 "$HOME/.config/godot"/editor_settings-*.tres 2>/dev/null | tail -1)"
if [ -n "$SETTINGS" ]; then
	for pair in "export/android/android_sdk_path|$SDK" "export/android/java_sdk_path|$JAVA_HOME" \
			"export/android/debug_keystore|$HOME/.android/debug.keystore" "export/android/debug_keystore_user|androiddebugkey" \
			"export/android/debug_keystore_pass|android"; do
		key="${pair%%|*}"
		value="${pair#*|}"
		if grep -q "^$key = " "$SETTINGS"; then
			sed -i "s|^$key = .*|$key = \"$value\"|" "$SETTINGS"
		else
			sed -i "/^\[resource\]/a $key = \"$value\"" "$SETTINGS"
		fi
	done
	echo "written to $SETTINGS"
else
	echo "Open the Godot editor once, then run this again to write the Android paths into its settings."
fi
echo "Done. Start the emulator with tools/android/run_emulator.sh"
