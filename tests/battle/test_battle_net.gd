extends TTest
## TBattleNet over TNetLoopback with latency and jitter: challenges, two clients battling through
## the host, the host playing, private data never on the other side's wire, stale and illegal
## choices, leaving, timeouts, the host leaving, spectators and message sizes.

const LATENCY: int = 3
const JITTER: int = 3
const TICK_LIMIT: int = 6000


class Peer:
	extends RefCounted
	var session: TNetSession
	var net: TBattleNet
	var wire: Array[PackedByteArray] = []
	var challenges: Array[Array] = []
	var closed: Array[Array] = []
	var clients: Array[TBattleNetClient] = []
	var seats: Array[TBattleTestSeat] = []
	var autoplay: bool = true

	func on_wire(_from: int, packet: PackedByteArray) -> void:
		wire.append(packet)

	func on_challenged(challenger: int, id: int, format: String) -> void:
		challenges.append([challenger, id, format])

	func on_closed(peer: int, id: int, reason: String) -> void:
		closed.append([peer, id, reason])

	func on_started(client: TBattleNetClient) -> void:
		clients.append(client)
		var seat: TBattleTestSeat = TBattleTestSeat.new(client, "net-%d-%s" % [session.local_peer_id(), client.side])
		seat.autoplay = autoplay
		seats.append(seat)


var hub: TNetLoopback
var peers: Array[Peer] = []
var host: Peer
var backends: Array[TScriptedBattleBackend] = []


func run() -> void:
	_test_challenge_flow()
	_test_two_clients()
	_test_host_playing()
	_test_doubles()
	_test_stale_and_illegal()
	_test_player_leaves()
	_test_timeout()
	_test_host_leaves()
	_test_spectator()
	_test_message_sizes()
	_teardown()


func _teardown() -> void:
	for p: Peer in peers:
		p.net.dispose()
		p.session.leave()
	peers.clear()
	host = null
	hub = null
	backends.clear()


func _setup(clients: int, dedicated: bool = false) -> void:
	_teardown()
	hub = TNetLoopback.new()
	hub.latency = LATENCY
	hub.set_jitter(JITTER, 11)
	host = _make_peer("Host")
	host.session.host(hub.create_server(), dedicated)
	host.net.backend_factory = _make_backend
	for i: int in clients:
		var p: Peer = _make_peer(["Ann", "Bob", "Cy"][i])
		p.session.join(hub.create_client(i + 2))
	check(_run_until(func() -> bool:
		for p: Peer in peers:
			if not p.session.is_online():
				return false
		return host.session.players().size() == clients + (0 if dedicated else 1)), "setup: everyone is online")
	for p: Peer in peers:
		if p != host:
			p.session.api.peer_packet.connect(p.on_wire)


func _make_backend() -> TBattleBackend:
	var backend: TScriptedBattleBackend = TScriptedBattleBackend.new()
	backend.turn_delay_ms = 3
	backends.append(backend)
	return backend


func _make_peer(player_name: String) -> Peer:
	var p: Peer = Peer.new()
	p.session = TNetSession.new()
	p.session.game_id = "battle_net_test"
	p.session.player_name = player_name
	p.net = TBattleNet.new(p.session)
	p.net.capture = true
	p.net.challenged.connect(p.on_challenged)
	p.net.challenge_closed.connect(p.on_closed)
	p.net.battle_started.connect(p.on_started)
	peers.append(p)
	return p


func _tick(n: int = 1) -> void:
	for i: int in n:
		hub.advance()
		for p: Peer in peers:
			if p.session.is_active():
				p.session.poll()
			p.net.poll()
		OS.delay_usec(300)


func _run_until(condition: Callable, limit: int = TICK_LIMIT) -> bool:
	for i: int in limit:
		if condition.call():
			return true
		_tick()
	return condition.call()


func _peer(id: int) -> Peer:
	for p: Peer in peers:
		if p.session.local_peer_id() == id:
			return p
	return null


func _battle(from: Peer, to: Peer, format: String = TBattleBackend.SINGLES) -> Array[TBattleTestSeat]:
	var to_id: int = to.session.local_peer_id()
	var id: int = from.net.challenge(to_id, format, TBattleFixtures.TEAM_A)
	check(id > 0, "a challenge is sent")
	check(_run_until(func() -> bool: return not to.challenges.is_empty()), "the challenge arrives")
	var incoming: Array = to.challenges.pop_back()
	check_eq(incoming[0], from.session.local_peer_id(), "the challenge names the challenger")
	check_eq(incoming[2], format, "the challenge carries the format")
	to.net.accept(int(incoming[0]), int(incoming[1]), TBattleFixtures.TEAM_B)
	check(_run_until(func() -> bool: return not from.clients.is_empty() and not to.clients.is_empty()), "both get battle_started")
	var a: TBattleNetClient = from.clients.pop_back()
	var b: TBattleNetClient = to.clients.pop_back()
	check(a.side == "p1" and b.side == "p2", "the challenger is p1 and the challenged p2")
	check_eq(a.battle_id, b.battle_id, "same battle id")
	check_eq(a.opponent_peer, to_id, "the client knows its opponent")
	var seats: Array[TBattleTestSeat] = [from.seats.pop_back(), to.seats.pop_back()]
	return seats


func _finish_battle(seats: Array[TBattleTestSeat], label: String) -> void:
	check(_run_until(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0), "%s: the battle ends for both" % label)
	check_eq(seats[0].winner, seats[1].winner, "%s: both see the same winner" % label)
	check(not seats[0].winner.is_empty(), "%s: someone wins (%s)" % [label, seats[0].winner])
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "%s: no legal choice rejected (%s %s)" % [label, seats[0].rejections, seats[1].rejections])
	check(seats[0].requests.size() >= 2 and seats[1].requests.size() >= 2, "%s: requests arrive on both sides" % label)
	for backend: TScriptedBattleBackend in backends:
		check_eq(backend.main_thread_calls, 0, "%s: the host simulates on a worker thread" % label)


func _wire_text(packets: Array[PackedByteArray]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for packet: PackedByteArray in packets:
		var raw: PackedByteArray = packet.duplicate()
		for i: int in raw.size():
			if raw[i] == 0 or raw[i] > 127:
				raw[i] = 1
		parts.append(raw.get_string_from_ascii())
		if packet.size() > 2 and packet[0] == TBattleNet.CHANNEL:
			var b: StreamPeerBuffer = StreamPeerBuffer.new()
			b.data_array = packet
			var kind: int = packet[1]
			if kind == TBattleNet.MSG_EVENTS or kind == TBattleNet.MSG_REQUEST or kind == TBattleNet.MSG_REJECTED:
				b.seek(4)
				parts.append(TBattleNet.read_blob(b).get_string_from_utf8())
	return "\n".join(parts)


func _check_wire(p: Peer, side: String, label: String, wire: Array[PackedByteArray]) -> void:
	var text: String = _wire_text(wire)
	var other: String = "p2" if side == "p1" else "p1"
	var leak: String = TBattleFixtures.find_any(text, TBattleFixtures.secrets_of(other))
	check(leak.is_empty(), "%s: %s's private data never reaches peer %d (found '%s')" % [label, other, p.session.local_peer_id(), leak])
	check(not TBattleFixtures.find_any(text, TBattleFixtures.secrets_of(side)).is_empty(), "%s: peer %d does get its own private data" % [label, p.session.local_peer_id()])
	var team: String = TBattleFixtures.TEAM_B if other == "p2" else TBattleFixtures.TEAM_A
	check(not text.contains(team.substr(0, 40)), "%s: the opponent's team text is never relayed" % label)


func _test_challenge_flow() -> void:
	_setup(3)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var cy: Peer = _peer(4)
	var id: int = ann.net.challenge(3, TBattleBackend.SINGLES, TBattleFixtures.TEAM_A)
	check(_run_until(func() -> bool: return not bob.challenges.is_empty()), "challenge: Bob is challenged")
	check_eq(bob.challenges[0], [2, id, TBattleBackend.SINGLES], "challenge: from Ann, with its id and format")
	check(cy.challenges.is_empty(), "challenge: nobody else hears of it")
	bob.net.decline(2, id)
	check(_run_until(func() -> bool: return not ann.closed.is_empty()), "decline: Ann hears back")
	check_eq(ann.closed[0], [3, id, _closed("DECLINED")], "decline: closed as declined")
	var second: int = ann.net.challenge(3, TBattleBackend.DOUBLES, TBattleFixtures.TEAM_A)
	check(_run_until(func() -> bool: return bob.challenges.size() == 2), "cancel: second challenge arrives")
	ann.net.cancel_challenge(second)
	check(_run_until(func() -> bool: return bob.closed.size() == 1 and ann.closed.size() == 2), "cancel: both hear of it")
	check_eq(bob.closed[0], [2, second, _closed("CANCELLED")], "cancel: Bob sees it cancelled")
	check(bob.net.pending_incoming().is_empty(), "cancel: Bob has no pending challenge")
	ann.net.challenge(2, TBattleBackend.SINGLES, TBattleFixtures.TEAM_A)
	ann.net.challenge(99, TBattleBackend.SINGLES, TBattleFixtures.TEAM_A)
	check(_run_until(func() -> bool: return ann.closed.size() == 4), "invalid: self and unknown targets are refused")
	check_eq(ann.closed[2][2], _closed("INVALID"), "invalid: self")
	check_eq(ann.closed[3][2], _closed("INVALID"), "invalid: unknown peer")
	check_eq(ann.net.challenge(3, "triples", TBattleFixtures.TEAM_A), -1, "invalid: unknown format is not sent")
	var third: int = cy.net.challenge(3, TBattleBackend.SINGLES, TBattleFixtures.TEAM_A)
	check(_run_until(func() -> bool: return bob.challenges.size() == 3), "gone: challenge to Bob")
	bob.session.leave()
	check(_run_until(func() -> bool: return cy.closed.size() == 1), "gone: Cy hears Bob left")
	check_eq(cy.closed[0], [3, third, _closed("GONE")], "gone: closed as gone")
	check_eq(host.net.hosted_battles(), 0, "challenges alone start no battle")


func _closed(name: String) -> String:
	return "BATTLE_CHALLENGE_" + name


func _test_two_clients() -> void:
	_setup(2, true)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var seats: Array[TBattleTestSeat] = _battle(ann, bob)
	check_eq(host.net.hosted_battles(), 1, "two clients: the dedicated host runs the battle")
	_finish_battle(seats, "two clients")
	check_eq(host.net.hosted_battles(), 0, "two clients: the host forgets it at the end")
	_check_wire(ann, "p1", "two clients", ann.wire)
	_check_wire(bob, "p2", "two clients", bob.wire)
	check(seats[0].text().contains("|player|p1|Ann"), "two clients: names come from the session")
	var hosted_session_seen: bool = false
	for p: Peer in [ann, bob]:
		for packet: PackedByteArray in p.wire:
			hosted_session_seen = hosted_session_seen or (packet.size() > 1 and packet[0] == TBattleNet.CHANNEL and packet[1] == TBattleNet.MSG_EVENTS)
	check(hosted_session_seen, "two clients: events travel on the battle channel")


func _test_host_playing() -> void:
	_setup(1)
	var ann: Peer = _peer(2)
	var seats: Array[TBattleTestSeat] = _battle(host, ann)
	_finish_battle(seats, "host playing")
	_check_wire(host, "p1", "host playing (host's own seat)", host.net.received)
	_check_wire(ann, "p2", "host playing", ann.wire)
	var host_packets: int = 0
	for packet: PackedByteArray in ann.wire:
		host_packets += 1 if packet[0] == TBattleNet.CHANNEL else 0
	check(host_packets > 0, "host playing: the client got the battle over the network (%d packets)" % host_packets)


func _test_doubles() -> void:
	_setup(2)
	var seats: Array[TBattleTestSeat] = _battle(_peer(2), _peer(3), TBattleBackend.DOUBLES)
	_finish_battle(seats, "doubles")
	check_eq(seats[0].requests[0].active.size(), 2, "doubles: two active slots in the request")
	check_eq(seats[0].client.format, TBattleBackend.DOUBLES, "doubles: the client knows the format")


func _test_stale_and_illegal() -> void:
	_setup(2)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	ann.autoplay = false
	var seats: Array[TBattleTestSeat] = _battle(ann, bob)
	check(_run_until(func() -> bool: return seats[0].requests.size() == 1), "stale: Ann gets her first request")
	var first: TBattleRequest = seats[0].requests[0]
	seats[0].client.choose("move 9")
	check(_run_until(func() -> bool: return seats[0].rejections.size() == 1), "illegal: rejected by the host")
	check(seats[0].rejections[0].begins_with("[Invalid choice]"), "illegal: with the simulator's message (%s)" % seats[0].rejections[0])
	seats[0].client.choose("move 1\n>p2 forfeit")
	check(_run_until(func() -> bool: return seats[0].rejections.size() == 2), "malformed: rejected")
	check_eq(seats[0].rejections[1], TBattleSession.REJECT_MALFORMED, "malformed: as malformed")
	seats[0].client.choose("move 1")
	check(_run_until(func() -> bool: return seats[0].requests.size() == 2), "stale: the turn resolves")
	seats[0].client.last_request = first
	seats[0].client.choose("move 1")
	check(_run_until(func() -> bool: return seats[0].rejections.size() == 3), "stale: an answer to an old request is rejected")
	check_eq(seats[0].rejections[2], TBattleSession.REJECT_STALE, "stale: as stale")
	var forged: StreamPeerBuffer = StreamPeerBuffer.new()
	forged.put_u8(TBattleNet.CHANNEL)
	forged.put_u8(TBattleNet.MSG_FORFEIT)
	forged.put_u16(seats[0].client.battle_id)
	var cy_session: TNetSession = TNetSession.new()
	cy_session.game_id = "battle_net_test"
	cy_session.join(hub.create_client(9))
	for i: int in 30:
		hub.advance()
		cy_session.poll()
		_tick()
	cy_session.send_to_authority(forged.data_array)
	_tick(20)
	check(seats[0].client.is_active() and seats[1].client.is_active(), "forged: a peer outside the battle cannot forfeit it")
	cy_session.leave()
	seats[0].autoplay = true
	seats[0].client.last_request = seats[0].requests[1]
	seats[0].client.choose(seats[0].bot.choose(seats[0].requests[1]))
	check(_run_until(func() -> bool: return seats[0].ended > 0), "stale: the battle goes on to its end")


func _test_player_leaves() -> void:
	_setup(2)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	bob.autoplay = false
	var seats: Array[TBattleTestSeat] = _battle(ann, bob)
	check(_run_until(func() -> bool: return seats[1].requests.size() == 1), "leave: battle under way")
	bob.session.leave()
	check(_run_until(func() -> bool: return seats[0].ended > 0), "leave: Ann's battle ends")
	check_eq(seats[0].winner, "Ann", "leave: Ann wins")
	check_eq((seats[0].client as TBattleNetClient).end_reason, TBattleNet.REASON_OPPONENT_LEFT, "leave: because the opponent left")
	check(seats[0].text().contains("|win|Ann"), "leave: a win line reaches Ann")
	check_eq(seats[1].ended, 1, "leave: the one who left also sees the end")
	check_eq((seats[1].client as TBattleNetClient).end_reason, TBattleNet.REASON_HOST_LEFT, "leave: for whoever left, the host is gone")
	check(_run_until(func() -> bool: return host.net.hosted_battles() == 0), "leave: the host drops the battle")


func _test_timeout() -> void:
	_setup(2)
	host.net.choice_timeout_ticks = 40
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	bob.autoplay = false
	var seats: Array[TBattleTestSeat] = _battle(ann, bob)
	check(_run_until(func() -> bool: return seats[1].requests.size() == 1), "timeout: Bob has a request")
	var waited: int = 0
	while seats[0].ended == 0 and waited < 400:
		_tick()
		waited += 1
	check(seats[0].ended > 0 and waited >= 40 - LATENCY * 2, "timeout: Bob forfeits after the configured time (%d ticks)" % waited)
	check_eq(seats[0].winner, "Ann", "timeout: Ann wins")
	check_eq((seats[0].client as TBattleNetClient).end_reason, TBattleNet.REASON_TIMEOUT, "timeout: reason for Ann")
	check(_run_until(func() -> bool: return seats[1].ended > 0), "timeout: Bob sees the end")
	check_eq((seats[1].client as TBattleNetClient).end_reason, TBattleNet.REASON_TIMEOUT, "timeout: reason for Bob")


func _test_host_leaves() -> void:
	_setup(2)
	var seats: Array[TBattleTestSeat] = _battle(_peer(2), _peer(3))
	check(_run_until(func() -> bool: return seats[0].requests.size() >= 2), "host leaves: battle under way")
	host.session.leave()
	check(_run_until(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0), "host leaves: the battle ends for both clients")
	for seat: TBattleTestSeat in seats:
		check_eq((seat.client as TBattleNetClient).end_reason, TBattleNet.REASON_HOST_LEFT, "host leaves: reason")
		check(not seat.client.is_active(), "host leaves: client inactive")
	check_eq(host.net.hosted_battles(), 0, "host leaves: the host's sessions are cancelled")


func _test_spectator() -> void:
	_setup(3)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var cy: Peer = _peer(4)
	var seats: Array[TBattleTestSeat] = _battle(ann, bob)
	check(_run_until(func() -> bool: return seats[0].requests.size() >= 2), "spectator: battle under way")
	cy.wire.clear()
	cy.net.spectate(2)
	check(_run_until(func() -> bool: return not cy.clients.is_empty()), "spectator: Cy joins as spectator")
	var watcher: TBattleTestSeat = cy.seats[0]
	check(cy.clients[0].is_spectator(), "spectator: no side")
	_finish_battle(seats, "spectator")
	check(_run_until(func() -> bool: return watcher.ended > 0), "spectator: sees the end")
	check_eq(watcher.winner, seats[0].winner, "spectator: same winner")
	check(watcher.requests.is_empty(), "spectator: never gets requests")
	check(watcher.text().contains("|player|p1|Ann") and watcher.text().contains("|turn|1"), "spectator: gets the backlog from the start")
	var text: String = _wire_text(cy.wire)
	var leak: String = TBattleFixtures.find_any(text, TBattleFixtures.secrets_of("p1") + TBattleFixtures.secrets_of("p2"))
	check(leak.is_empty(), "spectator: no private data of either side on the wire (%s)" % leak)


func _test_message_sizes() -> void:
	_setup(2)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	_finish_battle(_battle(ann, bob), "sizes")
	var sizes: Dictionary[int, int] = host.net.max_sizes.duplicate()
	for p: Peer in [ann, bob]:
		for kind: int in p.net.max_sizes:
			sizes[kind] = maxi(sizes.get(kind, 0), p.net.max_sizes[kind])
	var names: Dictionary[int, String] = {TBattleNet.MSG_CHALLENGE: "challenge", TBattleNet.MSG_ACCEPT: "accept",
		TBattleNet.MSG_CHOICE: "choice", TBattleNet.MSG_CHALLENGED: "challenged", TBattleNet.MSG_BATTLE_START: "start",
		TBattleNet.MSG_EVENTS: "events", TBattleNet.MSG_REQUEST: "request", TBattleNet.MSG_END: "end"}
	var report: PackedStringArray = PackedStringArray()
	for kind: int in names:
		report.append("%s %d" % [names[kind], sizes.get(kind, 0)])
	print("battle net max message sizes (bytes): ", ", ".join(report))
	var traffic: int = 0
	for packet: PackedByteArray in ann.wire:
		traffic += packet.size() if packet[0] == TBattleNet.CHANNEL else 0
	print("battle net: Ann received %d bytes on the battle channel for a whole battle" % traffic)
	check(sizes[TBattleNet.MSG_CHOICE] <= 24, "sizes: a choice is small (%d)" % sizes[TBattleNet.MSG_CHOICE])
	check(sizes[TBattleNet.MSG_BATTLE_START] <= 20, "sizes: battle start (%d)" % sizes[TBattleNet.MSG_BATTLE_START])
	check(sizes[TBattleNet.MSG_CHALLENGED] <= 12, "sizes: challenged (%d)" % sizes[TBattleNet.MSG_CHALLENGED])
	check(sizes[TBattleNet.MSG_REQUEST] < 700, "sizes: a request is compressed (%d)" % sizes[TBattleNet.MSG_REQUEST])
	check(sizes[TBattleNet.MSG_CHALLENGE] < TBattleFixtures.TEAM_A.length(), "sizes: the team is compressed (%d of %d)" % [sizes[TBattleNet.MSG_CHALLENGE], TBattleFixtures.TEAM_A.length()])
	var raw: String = JSON.stringify(_last_request(ann).raw)
	print("battle net: request JSON %d bytes raw, %d sent" % [raw.length(), sizes[TBattleNet.MSG_REQUEST]])


func _last_request(p: Peer) -> TBattleRequest:
	for packet: PackedByteArray in p.net.received:
		if packet[1] == TBattleNet.MSG_REQUEST:
			var b: StreamPeerBuffer = StreamPeerBuffer.new()
			b.data_array = packet
			b.seek(4)
			return TBattleRequest.from_dict("p1", JSON.parse_string(TBattleNet.read_blob(b).get_string_from_utf8()))
	return TBattleRequest.new()
