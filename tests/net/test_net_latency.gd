extends "res://tests/net/test_net_map_change.gd"
## test_net_map_change between two far away countries: the guest reaches the host through a
## TNetDelayRelay (150 ms each way plus up to 30 ms of jitter, 2 % of packets lost, about a 300 ms
## round trip, like South America to East Asia). Everything must still work, and it reports what
## the players feel: the round trip ENet measures, how long the host takes to see the guest start
## walking and to see it on the next map, and how many of the guest's steps were corrected.
## TESSERA_NET_ONE_WAY_MS, TESSERA_NET_JITTER_MS and TESSERA_NET_LOSS change the route.

var relay: TNetDelayRelay


func guest_port(host_port: int) -> int:
	var one_way: float = _env_float("TESSERA_NET_ONE_WAY_MS", 150.0)
	var jitter: float = _env_float("TESSERA_NET_JITTER_MS", 30.0)
	var loss: float = _env_float("TESSERA_NET_LOSS", 0.02)
	relay = TNetDelayRelay.new(host_port + 1, host_port, one_way, jitter, loss)
	check_eq(relay.start(), OK, "a relay puts %.0f ms (+%.0f jitter, %.0f %% loss) each way between the games" % [one_way, jitter, loss * 100.0])
	return host_port + 1


func measure() -> void:
	var go: PackedStringArray = line("go")
	var crossed: PackedStringArray = line("scene Route102")
	var apart: PackedStringArray = line("apart")
	var back: PackedStringArray = line("back")
	var go_ms: int = go[2].to_int() if go.size() >= 3 else 0
	var rtt: int = apart[5].to_int() if apart.size() >= 7 else -1
	var corrections: int = back[6].to_int() if back.size() >= 7 else -1
	var walk_lag: int = seen_moving_ms - go_ms if go_ms > 0 and seen_moving_ms > 0 else -1
	var cross_ms: int = crossed[3].to_int() if crossed.size() >= 4 else 0
	var room_lag: int = seen_on_route_ms - cross_ms if cross_ms > 0 and seen_on_route_ms > 0 else -1
	print("[latency] ENet round trip seen by the guest: %d ms" % rtt)
	print("[latency] host sees the guest start walking %d ms after it does" % walk_lag)
	print("[latency] host has the guest on Route 102 %d ms after the guest crosses" % room_lag)
	print("[latency] guest steps corrected by the host: %d on the guest, %d refused on the host" % [corrections, corrections_sent])
	print("[latency] relay forwarded %d packets, dropped %d" % [relay.forwarded, relay.dropped])
	check(rtt >= int(relay.one_way_ms * 2.0 * 0.8), "ENet measures the long round trip (%d ms)" % rtt)
	check(walk_lag > 0 and walk_lag < int(relay.one_way_ms + relay.jitter_ms) + 250, "the host sees the guest walk about one trip later (%d ms)" % walk_lag)
	check(room_lag > 0 and room_lag < int(relay.one_way_ms + relay.jitter_ms) * 2 + 400, "and on the next map within a round trip or so (%d ms)" % room_lag)
	check(corrections == 0, "the guest walks alone without being pulled back (%d corrections)" % corrections)
	relay.stop()


func _env_float(name: String, fallback: float) -> float:
	var v: String = OS.get_environment(name)
	return v.to_float() if v.is_valid_float() else fallback
