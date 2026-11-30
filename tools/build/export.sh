#!/bin/sh
# Exports Tessera with fresh project templates. An exported Tessera makes its projects from the
# bundles in app/bundles, so this packs them again from the sources first: exporting without it
# ships whatever bundles were last built, and new projects get old addons.
#   tools/build/export.sh [preset] [output] [godot command...]
# Defaults: the "Android" preset to build/android/tessera.apk, as a debug build
# (TESSERA_EXPORT=release for a release one).
cd "$(dirname "$0")/../.." || exit 1
preset="${1:-Android}"
output="${2:-build/android/tessera.apk}"
[ $# -gt 2 ] && shift 2 || set --
[ $# -eq 0 ] && set -- godot
mkdir -p "$(dirname "$output")"
"$@" --headless --path . -s res://tools/build/build_bundles.gd || { echo "export.sh: the bundles could not be built" >&2; exit 1; }
"$@" --headless --path . "--export-${TESSERA_EXPORT:-debug}" "$preset" "$output" || exit 1
[ -f "$output" ] || { echo "export.sh: $output was not written" >&2; exit 1; }
ls -l "$output" app/bundles
