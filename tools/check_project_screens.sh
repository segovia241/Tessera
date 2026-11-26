#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
parent="${TESSERA_PROJECT_CHECK_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/tessera_tests/project_check_$$}"
rm -rf "$parent"
mkdir -p "$parent"
godot_run() {
	TESSERA_GODOT_SLOTS="${TESSERA_GODOT_SLOTS:-3}" tests/godot_slot.sh systemd-run --user --scope -q -p MemoryMax=1500M -p MemorySwapMax=0 -- timeout 900 godot "$@"
}
godot_run --headless --path . -s res://tests/fixtures/project_check/make_project.gd -- "$parent" | grep "^PROJECT" || exit 1
project="$parent/Screen Check"
mkdir -p "$project/check"
cp tests/fixtures/project_check/check_screens.gd "$project/check/"
godot_run --headless --path "$project" --import > /dev/null 2>&1
output="$(godot_run --headless --path "$project" -s res://check/check_screens.gd 2>&1)"
echo "$output" | grep -E "^(OK|FAIL|DONE|SCREENS|BOOT|    )|SCRIPT ERROR|Parse Error"
status=0
echo "$output" | grep -q "^DONE bad=0" || status=1
if [ -z "${TESSERA_PROJECT_CHECK_DIR:-}" ]; then rm -rf "$parent"; fi
exit $status
