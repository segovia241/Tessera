extends TTest

const ENV: String = "TESSERA_REAL_UPNP"
const PORT_MIN: int = 41000
const PORT_MAX: int = 60000
const WAIT_MS: int = 30000


func run() -> void:
	if OS.get_environment(ENV) != "1":
		print("test_net_upnp_real: set %s=1 to ask the real router for a port mapping, skipping" % ENV)
		return
	var t: TNetEnetTransport = TNetEnetTransport.new()
	t.upnp_timeout_ms = 3000
	t.upnp_deadline_ms = 20000
	var got: Array = []
	t.upnp_finished.connect(func(mapped: bool, ip: String, message: String) -> void: got.append([mapped, ip, message]))
	var port: int = 0
	for attempt: int in 10:
		var p: int = randi_range(PORT_MIN, PORT_MAX)
		if t.host(p, 4) == OK:
			port = p
			break
	check(port > 0, "ENet hosts on a UDP port")
	if port == 0:
		return
	var deadline: int = Time.get_ticks_msec() + WAIT_MS
	while got.is_empty() and Time.get_ticks_msec() < deadline:
		t.poll()
		OS.delay_msec(10)
	check(not got.is_empty(), "UPnP reports a result before the deadline")
	if not got.is_empty():
		print("test_net_upnp_real: port %d mapped=%s public_address=%s message=%s" % [port, str(got[0][0]), got[0][1], got[0][2]])
	t.close()
	deadline = Time.get_ticks_msec() + WAIT_MS
	while t.background_work_pending() and Time.get_ticks_msec() < deadline:
		t.poll()
		OS.delay_msec(10)
	check(not t.background_work_pending(), "the mapping is removed after leaving")
	print("test_net_upnp_real: cleanup finished; check the router's UPnP table for a leftover \"%s\" entry on UDP %d" % [TNetEnetTransport.UPNP_DESCRIPTION, port])
