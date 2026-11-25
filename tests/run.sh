#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
lock_dir="${XDG_CACHE_HOME:-$HOME/.cache}/tessera_tests"
mkdir -p "$lock_dir"
memory_max="${TESSERA_TEST_MEMORY:-1500M}"
test_timeout="${TESSERA_TEST_TIMEOUT:-300}"
run_capped() {
	if command -v systemd-run >/dev/null 2>&1 && systemd-run --user --scope -q -p MemoryMax=1M true >/dev/null 2>&1; then
		systemd-run --user --scope -q -p MemoryMax="$memory_max" -p MemorySwapMax=0 -- timeout "$test_timeout" "$@"
	else
		timeout "$test_timeout" "$@"
	fi
}
exec 9>"$lock_dir/godot.lock"
flock 9
status=0
if [ "${TESSERA_TEST_IMPORT:-0}" = "1" ]; then
	tests/mem_guard.sh
	run_capped godot --headless --path . --import >/dev/null 2>&1
fi
for name in "$@"; do
	file="$(find tests -name "$name.gd" -not -path "tests/fixtures/*" -print -quit)"
	if [ -z "$file" ]; then
		echo "tests/run.sh: no test named $name" >&2
		status=1
		continue
	fi
	tests/mem_guard.sh
	if ! run_capped godot --headless --path . -s "res://$file"; then
		status=1
	fi
done
exit $status
