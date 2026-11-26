extends TTest
## Team battles over TNetLoopback (latency and jitter): two players team up against the host's
## computer player. Invitation flow (invalid, decline, cancel, accept, busy), a dedicated host, the
## host as one of the partners, privacy on each partner's wire (exact HP of its own side, only
## percentages and no sets of the AI side, never the other partner's request), a partner leaving
## (the computer plays its slot), both leaving and a partner running out of time.

const LATENCY: int = 3
const JITTER: int = 3
const TICK_LIMIT: int = 8000
const SEED: String = "sodium,00112233445566778899aabbccddeeff"
const REAL_A: String = "Charizard @ Charcoal\nAbility: Blaze\nLevel: 50\n- Flamethrower\n- Air Slash\n- Protect\n- Dragon Pulse\n\nPikachu @ Light Ball\nAbility: Static\nLevel: 50\n- Thunderbolt\n- Quick Attack\n- Protect\n- Iron Tail\n\nEevee @ Eviolite\nAbility: Adaptability\nLevel: 50\n- Return\n- Quick Attack\n- Protect\n- Bite"
const REAL_B: String = "Lucario @ Life Orb\nAbility: Inner Focus\nLevel: 50\n- Aura Sphere\n- Flash Cannon\n- Extreme Speed\n- Protect\n\nGengar @ Spell Tag\nAbility: Cursed Body\nLevel: 50\n- Shadow Ball\n- Sludge Bomb\n- Protect\n- Thunderbolt\n\nLapras @ Leftovers\nAbility: Water Absorb\nLevel: 50\n- Surf\n- Ice Beam\n- Protect\n- Body Slam"
const REAL_AI: String = "Garchomp @ Choice Scarf\nAbility: Rough Skin\nLevel: 50\n- Earthquake\n- Dragon Claw\n- Rock Slide\n- Iron Head\n\nSnorlax @ Leftovers\nAbility: Thick Fat\nLevel: 50\n- Body Slam\n- Earthquake\n- Protect\n- Crunch\n\nTyranitar @ Smooth Rock\nAbility: Sand Stream\nLevel: 50\n- Rock Slide\n- Crunch\n- Protect\n- Earthquake\n\nVenusaur @ Black Sludge\nAbility: Overgrow\nLevel: 50\n- Sludge Bomb\n- Giga Drain\n- Protect\n- Sleep Powder"
const REAL_SECRETS_A: PackedStringArray = ["charcoal", "lightball", "eviolite", "dragonpulse", "airslash", "adaptability"]
const REAL_SECRETS_B: PackedStringArray = ["lifeorb", "spelltag", "aurasphere", "flashcannon", "extremespeed", "sludgebomb", "innerfocus", "waterabsorb"]
const REAL_SECRETS_AI: PackedStringArray = ["choicescarf", "smoothrock", "blacksludge", "dragonclaw", "ironhead", "gigadrain", "sleeppowder", "roughskin", "thickfat"]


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
	var partner_waiting: Array[bool] = []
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
		client.partner_waiting_changed.connect(func(waiting: bool) -> void: partner_waiting.append(waiting))
		var seat: TBattleTestSeat = TBattleTestSeat.new(client, "net-%d-%s" % [session.local_peer_id(), client.seat])
		seat.autoplay = autoplay
		seats.append(seat)


var hub: TNetLoopback
var peers: Array[Peer] = []
var host: Peer


func run() -> void:
	time_limit = 420.0
	_test_flow()
	_test_dedicated()
	_test_host_partner()
	_test_host_invited()
	_test_rules()
	_test_partner_leaves()
	_test_both_leave()
	_test_timeout()
	_test_real_engine()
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


func _team_up(from: Peer, to: Peer, team_a: String = TBattleFixtures.PARTNER_A, team_b: String = TBattleFixtures.PARTNER_B) -> Array[TBattleTestSeat]:
	var id: int = from.net.invite_partner(to.session.local_peer_id(), team_a)
	check(id > 0, "an invitation is sent")
	check(_run_until(func() -> bool: return not to.invites.is_empty()), "the invitation arrives")
	var incoming: Array = to.invites.pop_back()
	check_eq(int(incoming[0]), from.session.local_peer_id(), "the invitation names the inviter")
	to.net.accept_partner(int(incoming[0]), int(incoming[1]), team_b)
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


func _finish_battle(seats: Array[TBattleTestSeat], label: String) -> void:
	check(_run_until(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0), "%s: the battle ends for both partners" % label)
	check_eq(seats[0].winner, seats[1].winner, "%s: both see the same winner (%s)" % [label, seats[0].winner])
	check(seats[0].winner in ["Ann & Bob", "Ann & Cy", "Host & Ann", "Ann & Host", "Rival"], "%s: the team or the computer wins (%s)" % [label, seats[0].winner])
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


## Every byte a peer received, as text: the raw packets (any channel) plus every inflated blob.
func _wire_text(packets: Array[PackedByteArray]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for packet: PackedByteArray in packets:
		var raw: PackedByteArray = packet.duplicate()
		for i: int in raw.size():
			if raw[i] == 0 or raw[i] > 127:
				raw[i] = 1
		parts.append(raw.get_string_from_ascii())
		if packet.size() > 4 and packet[0] == TBattleNet.CHANNEL:
			var kind: int = packet[1]
			if kind == TBattleNet.MSG_EVENTS or kind == TBattleNet.MSG_REQUEST or kind == TBattleNet.MSG_REJECTED:
				var b: StreamPeerBuffer = StreamPeerBuffer.new()
				b.data_array = packet
				b.seek(4)
				parts.append(TBattleNet.read_blob(b).get_string_from_utf8())
	return "\n".join(parts)


func _requests_on(packets: Array[PackedByteArray]) -> Array[TBattleRequest]:
	var result: Array[TBattleRequest] = []
	for text: String in _blobs(packets, TBattleNet.MSG_REQUEST):
		var data: Variant = JSON.parse_string(text)
		if data is Dictionary:
			result.append(TBattleRequest.from_dict("p1", data as Dictionary))
	return result


func _check_requests(packets: Array[PackedByteArray], seat: String, label: String) -> void:
	var requests: Array[TBattleRequest] = _requests_on(packets)
	check(not requests.is_empty(), "%s: %s gets requests" % [label, seat])
	var foreign_slot: int = 0
	var foreign_sets: int = 0
	var own_slot: int = 0
	var whole: int = 0
	for request: TBattleRequest in requests:
		check_eq(request.side, "p1", "%s: requests are p1's" % label)
		if request.is_wait() or request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
			continue
		if request.slots.is_empty():
			whole += 1
		for slot: int in request.active.size():
			if request.slots.has(slot):
				own_slot += 1
			elif not request.active[slot].moves.is_empty():
				foreign_slot += 1
		for member: TBattleRequest.TeamMember in request.team:
			if member.partner and (not member.moves.is_empty() or not member.item.is_empty()):
				foreign_sets += 1
	check_eq(whole, 0, "%s: %s never gets the whole side's request" % [label, seat])
	check_eq(foreign_slot, 0, "%s: %s never gets the moves of its partner's slot" % [label, seat])
	check_eq(foreign_sets, 0, "%s: %s never gets its partner's sets" % [label, seat])
	check(own_slot > 0, "%s: %s gets requests for its own slot (%d)" % [label, seat, own_slot])


func _check_wire(packets: Array[PackedByteArray], seat: String, label: String) -> void:
	var all: String = _wire_text(packets)
	var events: String = "\n".join(_blobs(packets, TBattleNet.MSG_EVENTS))
	var requests: String = "\n".join(_blobs(packets, TBattleNet.MSG_REQUEST))
	var partner_secrets: PackedStringArray = TBattleFixtures.SECRETS_PARTNER_B if seat == "p1a" else TBattleFixtures.SECRETS_PARTNER_A
	var own_secrets: PackedStringArray = TBattleFixtures.SECRETS_PARTNER_A if seat == "p1a" else TBattleFixtures.SECRETS_PARTNER_B
	var leak: String = TBattleFixtures.find_any(all, partner_secrets)
	check(leak.is_empty(), "%s: %s never receives its partner's request or set (found '%s')" % [label, seat, leak])
	var foe: String = TBattleFixtures.find_any(all, TBattleFixtures.secrets_of("p2"))
	check(foe.is_empty(), "%s: %s only gets percentages and no sets of the AI side (found '%s')" % [label, seat, foe])
	check(not TBattleFixtures.find_any(requests, own_secrets).is_empty(), "%s: %s does get its own set" % [label, seat])
	var ally_team: String = TBattleFixtures.PARTNER_B if seat == "p1a" else TBattleFixtures.PARTNER_A
	check(not TBattleFixtures.find_any(events, TBattleFixtures.exact_hp_texts(ally_team)).is_empty(), "%s: %s sees its ally's exact HP" % [label, seat])
	check(events.contains("|p2a: ") and events.contains("/100"), "%s: %s sees the AI side in percentages" % [label, seat])
	check(not all.contains(TBattleFixtures.TEAM_B.substr(0, 40)), "%s: the AI's team text is never relayed" % label)
	check(not all.contains(ally_team.substr(0, 30)), "%s: the partner's team text is never relayed" % label)
	check(not requests.contains("\"id\":\"p2\""), "%s: the AI side's requests never travel" % label)
	_check_requests(packets, seat, label)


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
	_finish_battle(seats, "flow")
	check(_run_until(func() -> bool: return host.net.hosted_battles() == 0), "flow: the host forgets the battle at the end")


func _test_dedicated() -> void:
	_setup(2, true)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob)
	_finish_battle(seats, "dedicated")
	_check_wire(ann.wire, "p1a", "dedicated")
	_check_wire(bob.wire, "p1b", "dedicated")
	check(ann.partner_waiting.has(true) and ann.partner_waiting.has(false), "dedicated: Ann hears when Bob owes a choice and when he made it (%d changes)" % ann.partner_waiting.size())
	check(bob.partner_waiting.has(true) and bob.partner_waiting.has(false), "dedicated: Bob hears the same about Ann (%d changes)" % bob.partner_waiting.size())
	check(not (seats[0].client as TBattleNetClient).partner_waiting, "dedicated: nobody owes a choice at the end")
	check(seats[0].text().contains("|player|p1|Ann & Bob"), "dedicated: the side is named after both partners")
	check(seats[0].text().contains("|player|p2|Rival"), "dedicated: the computer uses partner_ai_name")


func _test_host_partner() -> void:
	_setup(1, false)
	var ann: Peer = _peer(2)
	var seats: Array[TBattleTestSeat] = _team_up(host, ann)
	_finish_battle(seats, "host as partner")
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


func _test_host_invited() -> void:
	_setup(1, false)
	var ann: Peer = _peer(2)
	var seats: Array[TBattleTestSeat] = _team_up(ann, host)
	_finish_battle(seats, "host invited")
	_check_wire(ann.wire, "p1a", "host invited")
	_check_wire(host.net.received, "p1b", "host invited (host's own seat)")
	check(seats[0].text().contains("|player|p1|Ann & Host"), "host invited: the side is named after both partners")


func _test_rules() -> void:
	_setup(3, true)
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var cy: Peer = _peer(4)
	ann.autoplay = false
	bob.autoplay = false
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob)
	check(_run_until(func() -> bool: return seats[0].requests.size() == 1 and seats[1].requests.size() == 1), "rules: both partners get their first request")
	var a: TBattleNetClient = seats[0].client as TBattleNetClient
	var b: TBattleNetClient = seats[1].client as TBattleNetClient
	check_eq(seats[0].requests[0].slots, PackedInt32Array([0]), "rules: Ann's request is for slot a")
	check_eq(seats[1].requests[0].slots, PackedInt32Array([1]), "rules: Bob's request is for slot b")
	a.choose("move 1 1, move 1 1")
	a.choose("pass, move 1 1")
	a.choose("switch 4")
	a.choose("switch Pebble")
	b.choose("switch 3")
	b.choose("move 1 1, pass")
	check(_run_until(func() -> bool: return seats[0].rejections.size() == 4 and seats[1].rejections.size() == 2), "rules: the host rejects every foreign choice (%s / %s)" % [seats[0].rejections, seats[1].rejections])
	check_eq(seats[0].rejections, PackedStringArray([TBattleSession.REJECT_NOT_YOUR_SLOT, TBattleSession.REJECT_NOT_YOUR_SLOT,
		TBattleSession.REJECT_NOT_YOUR_POKEMON, TBattleSession.REJECT_NOT_YOUR_POKEMON]), "rules: Ann can neither choose for Bob's slot nor send in Bob's Pokémon")
	check_eq(seats[1].rejections, PackedStringArray([TBattleSession.REJECT_NOT_YOUR_POKEMON, TBattleSession.REJECT_NOT_YOUR_SLOT]), "rules: nor can Bob for Ann's")
	var forged: StreamPeerBuffer = StreamPeerBuffer.new()
	forged.put_u8(TBattleNet.CHANNEL)
	forged.put_u8(TBattleNet.MSG_CHOICE)
	forged.put_u16(a.battle_id)
	forged.put_u32(seats[0].requests[0].rqid)
	TNetCodec.put_str8(forged, "move 1 1")
	cy.session.send_to_authority(forged.data_array)
	_tick(20)
	check(host.net.hosted_session(a.battle_id).is_waiting_for("p1a"), "rules: a peer outside the battle cannot choose for a partner")
	a.choose("move 1 1")
	check(_run_until(func() -> bool: return not host.net.hosted_session(a.battle_id).is_waiting_for("p1a")), "rules: Ann's own choice is taken")
	check_eq(seats[0].requests.size(), 1, "rules: nothing goes on until Bob chooses too")
	b.choose("move 1 1")
	check(_run_until(func() -> bool: return seats[0].requests.size() >= 2 and seats[1].requests.size() >= 2), "rules: the merged choice resolves the turn")
	check_eq(seats[0].rejections.size() + seats[1].rejections.size(), 6, "rules: legal choices are not rejected")
	var foreign: int = 0
	for packet: PackedByteArray in ann.wire:
		if packet.size() > 1 and packet[0] == TBattleNet.CHANNEL and packet[1] == TBattleNet.MSG_REJECTED:
			foreign += 1
	check_eq(foreign, 4, "rules: Ann only receives her own rejections")
	seats[0].autoplay = true
	seats[1].autoplay = true
	for i: int in 2:
		var last: TBattleRequest = seats[i].requests.back()
		if not last.is_wait():
			seats[i].client.choose(seats[i].bot.choose(last))
	check(_run_until(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0), "rules: the battle still goes on to its end")


func _make_real_backend() -> TBattleBackend:
	return TShowdownEngine.new()


func _run_for(condition: Callable, ms: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + ms
	while not condition.call():
		if Time.get_ticks_msec() > deadline:
			return false
		_tick()
	return true


func _test_real_engine() -> void:
	_setup(2, true, REAL_AI)
	host.net.backend_factory = _make_real_backend
	host.net.choice_timeout_ticks = 0
	host.net.partner_ai_name = "Colress"
	var ann: Peer = _peer(2)
	var bob: Peer = _peer(3)
	var started: int = Time.get_ticks_msec()
	var seats: Array[TBattleTestSeat] = _team_up(ann, bob, REAL_A, REAL_B)
	check(_run_for(func() -> bool: return seats[0].ended > 0 and seats[1].ended > 0, 240000), "real: the partners' battle against the AI ends")
	check_eq(seats[0].winner, seats[1].winner, "real: same winner for both partners (%s)" % seats[0].winner)
	check(seats[0].winner == "Ann & Bob" or seats[0].winner == "Colress", "real: the team or the AI wins (%s)" % seats[0].winner)
	check(seats[0].rejections.is_empty() and seats[1].rejections.is_empty(), "real: every partner choice is accepted (%s %s)" % [seats[0].rejections, seats[1].rejections])
	check(seats[0].requests.size() > 2 and seats[1].requests.size() > 2, "real: requests reach both partners (%d, %d)" % [seats[0].requests.size(), seats[1].requests.size()])
	var wires: Array = [ann.wire, bob.wire]
	for i: int in 2:
		var seat: String = ["p1a", "p1b"][i]
		var packets: Array[PackedByteArray] = wires[i]
		var all: String = _wire_text(packets)
		var leak: String = TBattleFixtures.find_any(all, REAL_SECRETS_B if i == 0 else REAL_SECRETS_A)
		check(leak.is_empty(), "real: %s never receives its partner's request (found '%s')" % [seat, leak])
		var foe: String = TBattleFixtures.find_any(all, REAL_SECRETS_AI)
		check(foe.is_empty(), "real: %s never receives the AI's sets (found '%s')" % [seat, foe])
		check(not TBattleFixtures.find_any("\n".join(_blobs(packets, TBattleNet.MSG_REQUEST)), REAL_SECRETS_A if i == 0 else REAL_SECRETS_B).is_empty(), "real: %s gets its own set" % seat)
		_check_requests(packets, seat, "real")
		var max_hp: Dictionary[String, String] = {}
		for request: TBattleRequest in _requests_on(packets):
			for member: TBattleRequest.TeamMember in request.team:
				if member.max_hp > 0:
					max_hp[member.ident.get_slice(": ", 1)] = str(member.max_hp)
		var foe_exact: PackedStringArray = PackedStringArray()
		var ally_exact: int = 0
		var wrong: PackedStringArray = PackedStringArray()
		for event: TBattleEvent in seats[i].events:
			if event.type != "-damage" and event.type != "switch" and event.type != "-heal" and event.type != "drag":
				continue
			var hp: String = (event.arg(2) if event.type == "switch" or event.type == "drag" else event.arg(1)).get_slice(" ", 0)
			if hp.is_empty() or hp.begins_with("0"):
				continue
			if event.actor_side() == "p2":
				if not hp.ends_with("/100"):
					foe_exact.append(event.line)
				continue
			var mon: String = event.arg(0).get_slice(": ", 1)
			if max_hp.has(mon) and hp.get_slice("/", 1) != max_hp[mon]:
				wrong.append(event.line)
			if event.actor_slot() != ["a", "b"][i]:
				ally_exact += 1
		check(foe_exact.is_empty(), "real: %s only gets percentages for the AI side (%s)" % [seat, ", ".join(foe_exact.slice(0, 3))])
		check(wrong.is_empty(), "real: %s gets exact HP of every Pokémon of its side (%s)" % [seat, ", ".join(wrong.slice(0, 3))])
		check(ally_exact > 0, "real: %s sees its ally's HP lines (%d)" % [seat, ally_exact])
	var traffic: PackedInt32Array = PackedInt32Array([0, 0])
	for i: int in 2:
		for packet: PackedByteArray in wires[i]:
			traffic[i] += packet.size() if packet[0] == TBattleNet.CHANNEL else 0
	print("[partners net] real battle: %.1f s, winner %s, received %d / %d bytes" % [(Time.get_ticks_msec() - started) / 1000.0, seats[0].winner, traffic[0], traffic[1]])
	check(_run_for(func() -> bool: return host.net.hosted_battles() == 0, 10000), "real: the host drops the battle")
	for i: int in 20:
		_tick()
	check_eq(TShowdownEngine.open_battles(), 0, "real: no battle is left open")
