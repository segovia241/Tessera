#!/usr/bin/env bash
limit_kib=$(( ${TESSERA_MEM_START_LIMIT_MB:-10752} * 1024 ))
waited=0
while :; do
	total=$(awk '/^MemTotal:/{print $2}' /proc/meminfo)
	avail=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
	used=$(( total - avail ))
	[ "$used" -lt "$limit_kib" ] && exit 0
	[ "$waited" -eq 0 ] && echo "mem_guard: system uses $((used / 1024)) MB, waiting to stay under 12 GB" >&2
	waited=1
	sleep 5
done
