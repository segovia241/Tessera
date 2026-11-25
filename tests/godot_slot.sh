#!/usr/bin/env bash
dir="${XDG_CACHE_HOME:-$HOME/.cache}/tessera_tests"
slots="${TESSERA_GODOT_SLOTS:-5}"
cap_mb="${TESSERA_TEST_MEMORY_MB:-1536}"
ceiling_mb="${TESSERA_MEM_CEILING_MB:-12288}"
mkdir -p "$dir"
slot_file() {
	if [ "$1" -eq 0 ]; then echo "$dir/godot.lock"; else echo "$dir/godot.lock.$1"; fi
}
used_mb() {
	awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print int((t-a)/1024)}' /proc/meminfo
}
said=0
while :; do
	for i in $(seq 0 $((slots - 1))); do
		exec {fd}>"$(slot_file "$i")"
		if flock -n "$fd"; then
			busy=1
			for j in $(seq 0 $((slots - 1))); do
				[ "$j" -eq "$i" ] && continue
				exec {probe}>"$(slot_file "$j")"
				flock -n "$probe" || busy=$((busy + 1))
				exec {probe}>&-
			done
			if [ $(( $(used_mb) + cap_mb * busy )) -lt "$ceiling_mb" ]; then
				exec "$@"
			fi
			exec {fd}>&-
			break
		fi
		exec {fd}>&-
	done
	if [ "$said" -eq 0 ]; then
		echo "godot_slot: waiting for a free slot under ${ceiling_mb} MB (system uses $(used_mb) MB)" >&2
		said=1
	fi
	sleep 3
done
