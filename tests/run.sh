#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
status=0
for name in "$@"; do
	if ! godot --headless --path . -s "res://tests/$name.gd"; then
		status=1
	fi
done
exit $status
