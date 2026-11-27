#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
lock_dir="${XDG_CACHE_HOME:-$HOME/.cache}/tessera_tests"
mkdir -p "$lock_dir"
memory_max="${TESSERA_TEST_MEMORY:-1500M}"
test_timeout="${TESSERA_TEST_TIMEOUT:-300}"
run_capped() {
	if command -v systemd-run >/dev/null 2>&1 && systemd-run --user --scope -q -p MemoryMax=1M true >/dev/null 2>&1; then
		tests/godot_slot.sh systemd-run --user --scope -q -p MemoryMax="$memory_max" -p MemorySwapMax=0 -- timeout "$test_timeout" "$@"
	else
		tests/godot_slot.sh timeout "$test_timeout" "$@"
	fi
}
realtime_tests="test_net_latency test_net_map_change test_place_name test_emerald_maps test_script_vm test_wild_encounters test_wild_overworld test_party_battle test_battle_real test_battle_online test_battle_online_partners"
status=0
if [ "${TESSERA_TEST_IMPORT:-0}" = "1" ]; then
	run_capped godot --headless --path . --import >/dev/null 2>&1
fi
for name in "$@"; do
	file="$(find tests -name "$name.gd" -not -path "tests/fixtures/*" -print -quit)"
	if [ -z "$file" ]; then
		echo "tests/run.sh: no test named $name" >&2
		status=1
		continue
	fi
	speed=(--fixed-fps 60)
	if [ "${TESSERA_TEST_REALTIME:-0}" = "1" ] || [[ " $realtime_tests " == *" $name "* ]]; then
		speed=()
	fi
	if ! run_capped godot --headless "${speed[@]}" --path . -s "res://$file"; then
		status=1
	fi
done
exit $status
