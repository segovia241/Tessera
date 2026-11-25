#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
names=()
for test in tests/test_*.gd; do
	names+=("$(basename "$test" .gd)")
done
TESSERA_TEST_IMPORT="${TESSERA_TEST_IMPORT:-1}" exec tests/run.sh "${names[@]}"
