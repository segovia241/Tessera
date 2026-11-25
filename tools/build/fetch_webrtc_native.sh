#!/usr/bin/env bash
set -euo pipefail
version="1.2.2-stable"
sha256="98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5"
url="https://github.com/godotengine/webrtc-native/releases/download/${version}/godot-extension-webrtc_native.zip"
target="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/tessera_tests/webrtc-native"
mkdir -p "$cache"
zip="$cache/webrtc_native-${version}.zip"
if [ ! -f "$zip" ] || ! echo "$sha256  $zip" | sha256sum -c --status; then
	curl -fL --retry 3 -o "$zip.part" "$url"
	mv "$zip.part" "$zip"
fi
echo "$sha256  $zip" | sha256sum -c --status || { echo "checksum mismatch for $zip" >&2; exit 1; }
rm -rf "$cache/extracted"
mkdir -p "$cache/extracted"
unzip -q -o "$zip" -d "$cache/extracted"
mkdir -p "$target/addons"
rm -rf "$target/addons/webrtc_native"
cp -r "$cache/extracted/addons/webrtc_native" "$target/addons/"
echo "webrtc-native $version installed in $target/addons/webrtc_native"
