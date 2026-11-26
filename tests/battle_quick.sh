#!/usr/bin/env bash
set -u
cd "$(dirname "$0")/.."
quick="test_battle_session test_battle_scene test_wild_battle test_battle_mechanic_effects test_battle_camera test_battle_sprites"
full="$(find tests/pokebw2/battle -name 'test_*.gd' -printf '%f\n' | sed 's/\.gd$//' | sort | tr '\n' ' ')"
case "${1:-}" in
	--full) list="$full" ;;
	--list) echo "quick: $quick"; echo "full:  $full"; exit 0 ;;
	"") list="$quick" ;;
	*) echo "usage: tests/battle_quick.sh [--full|--list]" >&2; exit 2 ;;
esac
start=$(date +%s)
status=0
for name in $list; do
	t0=$(date +%s)
	line="$(TESSERA_GODOT_SLOTS="${TESSERA_GODOT_SLOTS:-3}" tests/run.sh "$name" 2>&1 | grep -E "checks|no test named" | tail -1)"
	printf '%4ss  %s\n' "$(( $(date +%s) - t0 ))" "${line:-$name: no result}"
	case "$line" in *" 0 failures, 0 script errors") ;; *) status=1 ;; esac
done
echo "total $(( $(date +%s) - start ))s, $([ $status -eq 0 ] && echo OK || echo FAILED)"
exit $status
