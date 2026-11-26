extends TTest
## Team battles over TNetLoopback (latency and jitter): two players team up against the host's
## computer player. Invitation flow (invalid, decline, cancel, accept, busy), a dedicated host, the
## host as one of the partners, privacy on each partner's wire (exact HP of its own side, only
## percentages and no sets of the AI side, never the other partner's request), a partner leaving
## (the computer plays its slot), both leaving and a partner running out of time.

const LATENCY: int = 3
const JITTER: int = 3
const TICK_LIMIT: int = 8000


class Peer:
	extends RefCounted
	var session: TNetSession
	var net: TBattleNet
	var wire: Array[PackedByteArray] = []
	var invites: Array[Array] = []
	var closed: Array[Array] = []
	var clients: Array[TBattleNetClient] = []
	var seats: Array[TBattleTestSeat] = []
	var partner_left: int = 0
	var autoplay: bool = true

	func on_wire(_from: int, packet: PackedByteArray) -> void:
		wire.append(packet)

	func on_invited(inviter: int, id: int) -> void:
		invites.append([inviter, id])

	func on_closed(peer: int, id: int, reason: String) -> void:
		closed.append([peer, id, reason])

	func on_started(client: TBattleNetClient) -> void:
		clients.append(client)
		client.partner_left.connect(func() -> void: partner_left += 1)
		var seat: TBattleTestSeat = TBattleTestSeat.new(client, "net-%d-%s" % [session.local_peer_id(), client.seat])
		seat.autoplay = autoplay
		seats.append(seat)


var hub: TNetLoopback
var peers: Array[Peer] = []
var host: Peer


func run() -> void:
	_test_flow()
	_test_dedicated()
	_test_host_partner()
	_test_partner_leaves()
	_test_both_leave()
	_test_timeout()
	_teardown()


func _teardown() -> void:
	for p: Peer in peers:
		p.net.dispose()
		p.session.leave()
	peers.clear()
	host = null
	hub = null


func _setup(clients: int, dedicated: bool, ai_team: String = TBattleFixtures.TEAM_B) -> void:
	_teardown()
	hub = TNetLoopback.new()
	hub.latency = LATENCY
	hub.set_jitter(JITTER, 13)
	host = _make_peer("Host")
	host.session.host(hub.create_server(), dedicated)
	host.net.backend_factory = _make_backend
	host.net.partner_ai_team = ai_team
	host.net.partner_ai_name = "Rival"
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
	backend.turn_delay_ms = 2
	return backend


func _make_peer(player_name: String) -> Peer:
	var p: Peer = Peer.new()
	p.session = TNetSession.new()
	p.session.game_id = "battle_partners_test"
	p.session.player_name = player_name
	p.net = TBattleNet.new(p.session)
	p.net.capture = true
	p.net.partner_invited.connect(p.on_invited)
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


func _team_up(from: Peer, to: Peer) -> Array[TBattleTestSeat]:
	var id: int = from.net.invite_partner(to.session.local_peer_id(), TBattleFixtures.PARTNER_A)
	check(id > 0, "an invitation is sent")
	check(_run_until(func() -> bool: return not to.invites.is_empty()), "the invitation arrives")
	var incoming: Array = to.invites.pop_back()
	check_eq(int(incoming[0]), from.session.local_peer_id(), "the invitation names the inviter")
	to.net.accept_partner(int(incoming[0]), int(incoming[1]), TBattleFixtures.PARTNER_B)
	check(_run_until(func() -> bool: return not from.clients.is_empty() and not to.clients.is_empty()), "both partners get battle_started")
	var a: TBattleNetClient = from.clients.pop_back()
	var b: TBattleNetClient = to.clients.pop_back()
	check(a.side == "p1" and b.side == "p1", "both partners are on p1")
	check(a.seat == "p1a" and b.seat == "p1b", "the inviter is p1a, the invited p1b (%s %s)" % [a.seat, b.seat])
	check(a.slots == PackedInt32Array([0]) and b.slots == PackedInt32Array([1]), "each partner owns its slot")
	check(a.partner_peer == to.session.local_peer_id() and b.partner_peer == from.session.local_peer_id(), "each knows its partner")
	check_eq(a.format, TBattleBackend.DOUBLES, "a team battle is doubles")
	var seats: Array[TBattleTestSeat] = [from.seats.pop_back(), to.seats.pop_back()]
	return seats


func _finish(seats: Array[TBattleTestSeat], label: String) -> void:
	check(_run_until(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0), "%s: the battle ends for both partners" % label)
	check_eq(seats[0].winner, seats[1].winner, "%s: both see the same winner (%s)" % [label, seats[0].winner])
	check(seats[0].winner == "Ann & Bob" or seats[0].winner == "Host & Ann" or seats[0].winner == "Rival", "%s: the team or the computer wins (%s)" % [label, seats[0].winner])
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "%s: no choice rejected (%s %s)" % [label, seats[0].rejections, seats[1].rejections])
	check(seats[0].requests.size() >= 2 and seats[1].requests.size() >= 2, "%s: requests reach both partners" % label)


func _blobs(packets: Array[PackedByteArray], kind: int) -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for packet: PackedByteArray in packets:
		if packet.size() > 4 and packet[0] == TBattleNet.CHANNEL and packet[1] == kind:
			var b: StreamPeerBuffer = StreamPeerBuffer.new()
			b.data_array = packet
			b.seek(4)
			result.append(TBattleNet.read_blob(b).get_string_from_utf8())
	return result


func _check_wire(packets: Array[PackedByteArray], seat: String, label: String) -> void:
	var events: String = "\n".join(_blobs(packets, TBattleNet.MSG_EVENTS))
	var requests: PackedStringArray = _blobs(packets, TBattleNet.MSG_REQUEST)
	var all: String = events + "\n" + "\n".join(requests)
	var partner_secrets: PackedStringArray = TBattleFixtures.SECRETS_PARTNER_B if seat == "p1a" else TBattleFixtures.SECRETS_PARTNER_A
	var own_secrets: PackedStringArray = TBattleFixtures.SECRETS_PARTNER_A if seat == "p1a" else TBattleFixtures.SECRETS_PARTNER_B
	var leak: String = TBattleFixtures.find_any(all, partner_secrets)
	check(leak.is_empty(), "%s: %s never receives its partner's request or set (found '%s')" % [label, seat, leak])
	var foe: String = TBattleFixtures.find_any(all, TBattleFixtures.secrets_of("p2"))
	check(foe.is_empty(), "%s: %s only gets percentages and no sets of the AI side (found '%s')" % [label, seat, foe])
	check(not TBattleFixtures.find_any("\n".join(requests), own_secrets).is_empty(), "%s: %s does get its own set" % [label, seat])
	var exact_ally: bool = not TBattleFixtures.find_any(events, TBattleFixtures.exact_hp_texts(TBattleFixtures.PARTNER_B if seat == "p1a" else TBattleFixtures.PARTNER_A)).is_empty()
	check(exact_ally, "%s: %s sees its ally's exact HP" % [label, seat])
	var mine: int = 0
	for text: String in requests:
		var data: Variant = JSON.parse_string(text)
		if not data is Dictionary:
			continue
		var request: TBattleRequest = TBattleRequest.from_dict("p1", data as Dictionary)
		for slot: int in request.slots:
			if not request.team[slot].partner:
				mine += 1
		for member: TBattleRequest.TeamMember in request.team:
			check(not member.partner or member.moves.is_empty(), "%s: the partner's members come without their sets" % label)
	check(mine > 0, "%s: %s's requests are for slots holding its own Pokémon (%d)" % [label, seat, mine])
	check(not all.contains(TBattleFixtures.TEAM_B.substr(0, 40)), "%s: the AI's team text is never relayed" % label)


func _test_flow() -> void:
	_setup(3, true, "")
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var cy: Peer = _peer(4)
	ann.net.invite_partner(3, TBattleFixtures.PARTNER_A)
	check(_run_until(func() -> bool: return ann.closed.size() == 1), "flow: without an AI team on the host invitations are refused")
	check_eq(ann.closed[0][2], "BATTLE_CHALLENGE_INVALID", "flow: as invalid")
	host.net.partner_ai_team = TBattleFixtures.TEAM_B
	ann.net.invite_partner(3, TBattleFixtures.TEAM_A + "\n" + TBattleFixtures.PARTNER_A)
	check(_run_until(func() -> bool: return ann.closed.size() == 2), "flow: a team over partner_team_size is refused")
	var id: int = ann.net.invite_partner(3, TBattleFixtures.PARTNER_A)
	check(_run_until(func() -> bool: return not bob.invites.is_empty()), "flow: Bob is invited")
	check_eq(bob.invites[0], [2, id], "flow: by Ann, with its id")
	check(cy.invites.is_empty(), "flow: nobody else hears of it")
	bob.net.decline_partner(2, id)
	check(_run_until(func() -> bool: return ann.closed.size() == 3), "flow: Ann hears the decline")
	check_eq(ann.closed[2], [3, id, "BATTLE_CHALLENGE_DECLINED"], "flow: closed as declined")
	var second: int = ann.net.invite_partner(3, TBattleFixtures.PARTNER_A)
	check(_run_until(func() -> bool: return bob.invites.size() == 2), "flow: a second invitation arrives")
	ann.net.cancel_partner(second)
	check(_run_until(func() -> bool: return bob.closed.size() == 1 and ann.closed.size() == 4), "flow: cancelling reaches both")
	check_eq(bob.closed[0], [2, second, "BATTLE_CHALLENGE_CANCELLED"], "flow: Bob sees it cancelled")
	var seats: Array[TBattleTestSeat] = _team_up(ann, cy)
	check_eq(host.net.hosted_battles(), 1, "flow: the host runs the team battle")
	var busy: int = bob.net.invite_partner(2, TBattleFixtures.PARTNER_B)
	check(_run_until(func() -> bool: return bob.closed.size() == 2), "flow: inviting a partner already in battle is refused")
	check_eq(bob.closed[1], [2, busy, "BATTLE_CHALLENGE_BUSY"], "flow: as busy")
	_finish(seats, "flow")
	check(_run_until(func() -> bool: return host.net.hosted_battles() == 0), "flow: the host forgets the battle at the end")


func _test_dedicated() -> void:
	_setup(2, true)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob)
	_finish(seats, "dedicated")
	_check_wire(ann.wire, "p1a", "dedicated")
	_check_wire(bob.wire, "p1b", "dedicated")
	check(seats[0].text().contains("|player|p1|Ann & Bob"), "dedicated: the side is named after both partners")
	check(seats[0].text().contains("|player|p2|Rival"), "dedicated: the computer uses partner_ai_name")


func _test_host_partner() -> void:
	_setup(1, false)
	var ann: Peer = _peer(2)
	var seats: Array[TBattleTestSeat] = _team_up(host, ann)
	_finish(seats, "host as partner")
	_check_wire(host.net.received, "p1a", "host as partner (host's own seat)")
	_check_wire(ann.wire, "p1b", "host as partner")


func _test_partner_leaves() -> void:
	_setup(2, true)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	bob.autoplay = false
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob)
	check(_run_until(func() -> bool: return seats[1].requests.size() == 1 and seats[0].requests.size() >= 1), "leave: the battle is under way")
	bob.session.leave()
	check(_run_until(func() -> bool: return ann.partner_left == 1), "leave: Ann hears her partner left")
	check_eq(seats[0].client.partner_peer if seats[0].client is TBattleNetClient else -1, 0, "leave: Ann has no partner peer any more")
	var before: int = seats[0].requests.size()
	check(_run_until(func() -> bool: return seats[0].ended > 0), "leave: the battle goes on with the computer in Bob's slot, to the end")
	check(seats[0].requests.size() > before, "leave: Ann keeps choosing for her slot (%d requests after)" % (seats[0].requests.size() - before))
	check(seats[0].rejections.is_empty(), "leave: Ann's choices are accepted")
	check_eq((seats[0].client as TBattleNetClient).end_reason, "", "leave: it ends normally")
	check(_run_until(func() -> bool: return host.net.hosted_battles() == 0), "leave: the host drops the battle at the end")


func _test_both_leave() -> void:
	_setup(2, true)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	ann.autoplay = false
	bob.autoplay = false
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob)
	check(_run_until(func() -> bool: return seats[1].requests.size() == 1), "both leave: under way")
	bob.session.leave()
	ann.session.leave()
	check(_run_until(func() -> bool: return host.net.hosted_battles() == 0), "both leave: the host cancels the battle")


func _test_timeout() -> void:
	_setup(2, true)
	host.net.choice_timeout_ticks = 40
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	bob.autoplay = false
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob)
	check(_run_until(func() -> bool: return seats[1].requests.size() == 1), "timeout: Bob has a request")
	var waited: int = 0
	while seats[0].requests.size() < 2 and waited < 600:
		_tick()
		waited += 1
	check(seats[0].requests.size() >= 2 and waited >= 40 - LATENCY * 2, "timeout: the computer answers Bob's request after the configured time and the turn goes on (%d ticks)" % waited)
	check_eq(seats[0].ended, 0, "timeout: nobody forfeits")
	check(_run_until(func() -> bool: return seats[1].requests.size() >= 2 or seats[0].ended > 0), "timeout: Bob still gets the next request")
