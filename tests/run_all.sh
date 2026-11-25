#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
godot --headless --path . --import >/dev/null 2>&1
status=0
for test in tests/test_*.gd; do
	if ! godot --headless --path . -s "res://$test"; then
		status=1
	fi
done
exit $status
