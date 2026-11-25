#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
names=()
while IFS= read -r test; do
	names+=("$(basename "$test" .gd)")
done < <(find tests -name "test_*.gd" -not -path "tests/manual/*" -not -path "tests/fixtures/*" | sort)
TESSERA_TEST_IMPORT="${TESSERA_TEST_IMPORT:-1}" exec tests/run.sh "${names[@]}"
