class_name TBattleNet
extends RefCounted
## Battles between players of a `TNetSession`, on one module channel. The host always runs the
## simulation, also for a battle between two clients: players challenge each other through it, each
## sends its own team to the host only, and the host builds the setup (with its own seed), runs a
## `TBattleSession` and sends each player only its side's filtered events and its own requests.
## Choices carry the request id; the host rejects stale or illegal ones. A player who leaves, or does
## not choose within `choice_timeout_ticks`, forfeits; when the host leaves every battle ends.
## Spectators get the public events. Create one on every peer and call `poll()` every tick after
## `TNetSession.poll()`.
##
## Team battles: `invite_partner` asks another player to team up against the computer. On accept
## the host runs a doubles battle with the inviter as "p1a", the invited player as "p1b" (each with
## its own team) and an AI on p2 with `partner_ai_team`. A partner who leaves is replaced by the
## computer for the rest of the battle (the other partner gets `partner_left`); one who runs out of
## time has that one request answered by the computer.

signal challenged(challenger: int, challenge_id: int, format: String)
signal challenge_closed(peer: int, challenge_id: int, reason: String)
signal battle_started(client: TBattleNetClient)
signal partner_invited(inviter: int, invite_id: int)

const CHANNEL: int = TNetSession.CHANNEL_CUSTOM_START + 8

const MSG_CHALLENGE: int = 1
const MSG_ACCEPT: int = 2
const MSG_DECLINE: int = 3
const MSG_CANCEL: int = 4
const MSG_CHOICE: int = 5
const MSG_UNDO: int = 6
const MSG_FORFEIT: int = 7
const MSG_SPECTATE: int = 8
const MSG_STOP_SPECTATING: int = 9
const MSG_INVITE: int = 10
## A team-up invitation that brings the computer's side too (`invite_partner` with `foe_team`): the
## blob holds the inviter's team, the computer's team and its name, split by `FOE_SEPARATOR`.
const MSG_INVITE_VS: int = 11
const FOE_SEPARATOR: String = "\u001e"
const MSG_CHALLENGED: int = 20
const MSG_CHALLENGE_CLOSED: int = 21
const MSG_BATTLE_START: int = 22
const MSG_EVENTS: int = 23
const MSG_REQUEST: int = 24
const MSG_REJECTED: int = 25
const MSG_END: int = 26
const MSG_INVITED: int = 27
const MSG_PARTNER_LEFT: int = 28
const MSG_PARTNER_WAITING: int = 29

const FLAG_DEFLATE: int = 1
const COMPRESS_FROM: int = 160
const MAX_BLOB: int = 1 << 20
const SPECTATOR: int = 255
const WHOLE_SIDE: int = 255
const PARTNER_FORMAT: int = 254

const CLOSED_DECLINED: int = 0
const CLOSED_CANCELLED: int = 1
const CLOSED_BUSY: int = 2
const CLOSED_GONE: int = 3
const CLOSED_INVALID: int = 4
const CLOSED_REASONS: Dictionary[int, String] = {
	CLOSED_DECLINED: "BATTLE_CHALLENGE_DECLINED",
	CLOSED_CANCELLED: "BATTLE_CHALLENGE_CANCELLED",
	CLOSED_BUSY: "BATTLE_CHALLENGE_BUSY",
	CLOSED_GONE: "BATTLE_CHALLENGE_GONE",
	CLOSED_INVALID: "BATTLE_CHALLENGE_INVALID",
}

const REASON_TIMEOUT: String = "BATTLE_END_TIMEOUT"
const REASON_OPPONENT_LEFT: String = "BATTLE_END_OPPONENT_LEFT"
const REASON_HOST_LEFT: String = "BATTLE_END_HOST_LEFT"
const END_REASONS: PackedStringArray = [
	TBattleSession.REASON_FINISHED,
	TBattleSession.REASON_FORFEIT,
	REASON_TIMEOUT,
	REASON_OPPONENT_LEFT,
	REASON_HOST_LEFT,
	TBattleSession.REASON_CANCELLED,
]
const FORMATS: PackedStringArray = [TBattleBackend.SINGLES, TBattleBackend.DOUBLES]

var session: TNetSession
var channel: int = CHANNEL
## Ticks a player may take to answer a request before forfeiting; 0 waits forever.
var choice_timeout_ticks: int = 60 * 120
var max_team_bytes: int = 8192
## Host: the computer's team in team battles; invitations are refused while it is empty.
var partner_ai_team: String = ""
var partner_ai_name: String = ""
## Host: makes the computer player of a team battle (a `TBattleAI`); by default a `TBattleRandomAI`.
var partner_ai_factory: Callable = Callable()
## Host: how many Pokémon each partner may bring.
var partner_team_size: int = 3
## Makes the host's simulators; by default `TBattleSession.backend_factory`.
var backend_factory: Callable = Callable()
## Sizes of the largest packet sent per message id, for measuring.
var max_sizes: Dictionary[int, int] = {}
## When true, every packet this peer receives as a player or spectator is kept in `received`.
var capture: bool = false
var received: Array[PackedByteArray] = []

var _challenge_counter: int = 0
var _battle_counter: int = 0
var _outgoing: Dictionary[int, int] = {}
var _incoming: Dictionary[int, int] = {}
var _clients: Dictionary[int, TBattleNetClient] = {}
var _challenges: Dictionary[int, HostChallenge] = {}
var _battles: Dictionary[int, HostBattle] = {}
var _player_battle: Dictionary[int, int] = {}
var _host_inbox: Array[PackedByteArray] = []
var _client_inbox: Array[PackedByteArray] = []


class HostChallenge:
	extends RefCounted
	var from: int = 0
	var to: int = 0
	var counter: int = 0
	var format: int = 0
	var team: String = ""
	var partners: bool = false
	var foe_team: String = ""
	var foe_name: String = ""


class HostBattle:
	extends RefCounted
	var id: int = 0
	var battle: TBattleSession
	var peers: Dictionary[String, int] = {}
	var spectators: Array[int] = []
	var deadlines: Dictionary[String, int] = {}
	var public_lines: PackedStringArray = PackedStringArray()


func _init(p_session: TNetSession, p_channel: int = CHANNEL) -> void:
	session = p_session
	channel = p_channel
	session.register_channel(channel, _on_packet)
	session.player_left.connect(_on_player_left)
	session.ended.connect(_on_session_ended)


func dispose() -> void:
	_end_everything(REASON_HOST_LEFT)
	session.unregister_channel(channel)
	if session.player_left.is_connected(_on_player_left):
		session.player_left.disconnect(_on_player_left)
	if session.ended.is_connected(_on_session_ended):
		session.ended.disconnect(_on_session_ended)


static func challenge_key(challenger: int, challenge_id: int) -> int:
	return (challenger << 16) | (challenge_id & 0xffff)


static func end_reason_code(reason: String) -> int:
	var code: int = END_REASONS.find(reason)
	return code if code >= 0 else 0


## Challenges `peer` (the host is peer 1) to a battle with `team`, which only the host will see.
## Returns the challenge id, or -1 if it cannot be sent.
func challenge(peer: int, format: String, team: String) -> int:
	if not session.is_online() or not FORMATS.has(format) or team.is_empty():
		return -1
	_challenge_counter = (_challenge_counter + 1) & 0xffff
	_outgoing[_challenge_counter] = peer
	var b: StreamPeerBuffer = _begin(MSG_CHALLENGE)
	b.put_u32(peer)
	b.put_u16(_challenge_counter)
	b.put_u8(FORMATS.find(format))
	_put_blob(b, team.to_utf8_buffer())
	_to_host(b.data_array)
	return _challenge_counter


## Asks `peer` to team up against the computer, bringing `team` (seen by the host only). Returns
## the invitation id, or -1. The answer comes as `battle_started` or `challenge_closed`. The
## computer plays the host's `partner_ai_team`, or `foe_team` (named `foe_name`) when given: the
## inviter's own encounter (a wild Pokémon, a trainer of its map).
func invite_partner(peer: int, team: String, foe_team: String = "", foe_name: String = "") -> int:
	if not session.is_online() or team.is_empty():
		return -1
	_challenge_counter = (_challenge_counter + 1) & 0xffff
	_outgoing[_challenge_counter] = peer
	var b: StreamPeerBuffer = _begin(MSG_INVITE if foe_team.is_empty() else MSG_INVITE_VS)
	b.put_u32(peer)
	b.put_u16(_challenge_counter)
	var text: String = team if foe_team.is_empty() else FOE_SEPARATOR.join(PackedStringArray([team, foe_team, foe_name]))
	_put_blob(b, text.to_utf8_buffer())
	_to_host(b.data_array)
	return _challenge_counter


## Accepts a partner invitation, bringing `team` (seen by the host only).
func accept_partner(inviter: int, invite_id: int, team: String) -> void:
	if _incoming.get(challenge_key(inviter, invite_id), -1) == PARTNER_FORMAT:
		_send_accept(inviter, invite_id, team)


func decline_partner(inviter: int, invite_id: int) -> void:
	decline(inviter, invite_id)


func cancel_partner(invite_id: int) -> void:
	cancel_challenge(invite_id)


func accept(challenger: int, challenge_id: int, team: String) -> void:
	var format: int = _incoming.get(challenge_key(challenger, challenge_id), -1)
	if format >= 0 and format < FORMATS.size():
		_send_accept(challenger, challenge_id, team)


func _send_accept(challenger: int, challenge_id: int, team: String) -> void:
	_incoming.erase(challenge_key(challenger, challenge_id))
	var b: StreamPeerBuffer = _begin(MSG_ACCEPT)
	b.put_u32(challenger)
	b.put_u16(challenge_id)
	_put_blob(b, team.to_utf8_buffer())
	_to_host(b.data_array)


func decline(challenger: int, challenge_id: int) -> void:
	if not _incoming.erase(challenge_key(challenger, challenge_id)):
		return
	var b: StreamPeerBuffer = _begin(MSG_DECLINE)
	b.put_u32(challenger)
	b.put_u16(challenge_id)
	_to_host(b.data_array)


func cancel_challenge(challenge_id: int) -> void:
	if not _outgoing.has(challenge_id):
		return
	var b: StreamPeerBuffer = _begin(MSG_CANCEL)
	b.put_u16(challenge_id)
	_to_host(b.data_array)


## Watches the battle `player` is in; `battle_started` brings a spectator client.
func spectate(player: int) -> void:
	var b: StreamPeerBuffer = _begin(MSG_SPECTATE)
	b.put_u32(player)
	_to_host(b.data_array)


func stop_spectating(client: TBattleNetClient) -> void:
	if not client.is_spectator() or not _clients.has(client.battle_id):
		return
	var b: StreamPeerBuffer = _begin(MSG_STOP_SPECTATING)
	b.put_u16(client.battle_id)
	_to_host(b.data_array)
	_clients.erase(client.battle_id)
	client.finish("", TBattleSession.REASON_CANCELLED)


func pending_outgoing() -> Dictionary[int, int]:
	return _outgoing


func pending_incoming() -> Array[int]:
	var keys: Array[int] = []
	keys.assign(_incoming.keys())
	return keys


func hosted_battles() -> int:
	return _battles.size()


func hosted_session(battle_id: int) -> TBattleSession:
	var hosted: HostBattle = _battles.get(battle_id)
	return hosted.battle if hosted != null else null


func poll() -> void:
	while not _host_inbox.is_empty():
		_on_host_packet(session.local_peer_id(), _host_inbox.pop_front())
	while not _client_inbox.is_empty():
		_on_client_packet(_client_inbox.pop_front())
	if _battles.is_empty():
		return
	for id: int in _battles.keys():
		var hosted: HostBattle = _battles.get(id)
		if hosted == null:
			continue
		hosted.battle.poll()
		for seat: String in hosted.deadlines.keys():
			if session.tick > hosted.deadlines[seat]:
				hosted.deadlines.erase(seat)
				if seat.length() == 3:
					hosted.battle.choose_for(seat)
				else:
					hosted.battle.forfeit(seat, REASON_TIMEOUT)


func send_choice(client: TBattleNetClient, choice: String) -> void:
	var b: StreamPeerBuffer = _begin(MSG_CHOICE)
	b.put_u16(client.battle_id)
	b.put_u32(client.last_request.rqid if client.last_request != null else 0)
	TNetCodec.put_str8(b, choice)
	_to_host(b.data_array)


func send_undo(client: TBattleNetClient) -> void:
	var b: StreamPeerBuffer = _begin(MSG_UNDO)
	b.put_u16(client.battle_id)
	b.put_u32(client.last_request.rqid if client.last_request != null else 0)
	_to_host(b.data_array)


func send_forfeit(client: TBattleNetClient) -> void:
	if client.is_spectator():
		stop_spectating(client)
		return
	var b: StreamPeerBuffer = _begin(MSG_FORFEIT)
	b.put_u16(client.battle_id)
	_to_host(b.data_array)


func _begin(kind: int) -> StreamPeerBuffer:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(channel)
	b.put_u8(kind)
	return b


func _put_blob(b: StreamPeerBuffer, bytes: PackedByteArray) -> void:
	if bytes.size() >= COMPRESS_FROM:
		var packed: PackedByteArray = bytes.compress(FileAccess.COMPRESSION_DEFLATE)
		if packed.size() < bytes.size():
			b.put_u8(FLAG_DEFLATE)
			b.put_data(packed)
			return
	b.put_u8(0)
	b.put_data(bytes)


static func read_blob(b: StreamPeerBuffer) -> PackedByteArray:
	if b.get_available_bytes() < 1:
		return PackedByteArray()
	var flags: int = b.get_u8()
	var rest: Array = b.get_data(b.get_available_bytes())
	var bytes: PackedByteArray = rest[1]
	if flags & FLAG_DEFLATE:
		return bytes.decompress_dynamic(MAX_BLOB, FileAccess.COMPRESSION_DEFLATE)
	return bytes


func _to_host(packet: PackedByteArray) -> void:
	_measure(packet)
	if session.is_host:
		_host_inbox.append(packet)
	else:
		session.send_to_authority(packet)


func _to_peer(peer: int, packet: PackedByteArray) -> void:
	_measure(packet)
	if peer == session.local_peer_id():
		_client_inbox.append(packet)
	elif session.players().has(peer):
		session.send(peer, packet)


func _measure(packet: PackedByteArray) -> void:
	var kind: int = packet[1]
	max_sizes[kind] = maxi(max_sizes.get(kind, 0), packet.size())


func _on_packet(from: int, packet: PackedByteArray) -> void:
	if packet.size() < 2:
		return
	if session.is_host:
		_on_host_packet(from, packet)
	elif from == TNetSession.AUTHORITY:
		_on_client_packet(packet)


func _reader(packet: PackedByteArray) -> StreamPeerBuffer:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(2)
	return b


func _is_player(peer: int) -> bool:
	if peer == TNetSession.AUTHORITY:
		return session.is_host and not session.dedicated
	return session.players().has(peer)


func _on_host_packet(from: int, packet: PackedByteArray) -> void:
	var b: StreamPeerBuffer = _reader(packet)
	match int(packet[1]):
		MSG_CHALLENGE:
			if b.get_available_bytes() < 8:
				return
			var to: int = b.get_u32()
			var counter: int = b.get_u16()
			var format: int = b.get_u8()
			_host_challenge(from, to, counter, format, read_blob(b).get_string_from_utf8())
		MSG_INVITE:
			if b.get_available_bytes() < 7:
				return
			var to: int = b.get_u32()
			var counter: int = b.get_u16()
			_host_challenge(from, to, counter, PARTNER_FORMAT, read_blob(b).get_string_from_utf8())
		MSG_INVITE_VS:
			if b.get_available_bytes() < 7:
				return
			var to: int = b.get_u32()
			var counter: int = b.get_u16()
			var parts: PackedStringArray = read_blob(b).get_string_from_utf8().split(FOE_SEPARATOR)
			if parts.size() != 3:
				return
			_host_challenge(from, to, counter, PARTNER_FORMAT, parts[0], parts[1], parts[2])
		MSG_ACCEPT:
			if b.get_available_bytes() < 7:
				return
			var challenger: int = b.get_u32()
			var counter: int = b.get_u16()
			_host_accept(from, challenger, counter, read_blob(b).get_string_from_utf8())
		MSG_DECLINE:
			if b.get_available_bytes() < 6:
				return
			var challenger: int = b.get_u32()
			var counter: int = b.get_u16()
			var key: int = challenge_key(challenger, counter)
			var open: HostChallenge = _challenges.get(key)
			if open != null and open.to == from:
				_challenges.erase(key)
				_send_closed(open.from, open, CLOSED_DECLINED)
		MSG_CANCEL:
			if b.get_available_bytes() < 2:
				return
			var counter: int = b.get_u16()
			var key: int = challenge_key(from, counter)
			var open: HostChallenge = _challenges.get(key)
			if open != null:
				_challenges.erase(key)
				_send_closed(open.to, open, CLOSED_CANCELLED)
				_send_closed(open.from, open, CLOSED_CANCELLED)
		MSG_CHOICE, MSG_UNDO, MSG_FORFEIT:
			if b.get_available_bytes() < 2:
				return
			var hosted: HostBattle = _battles.get(b.get_u16())
			if hosted == null:
				return
			var side: String = hosted.peers.find_key(from) if hosted.peers.values().has(from) else ""
			if side.is_empty():
				return
			if int(packet[1]) == MSG_FORFEIT:
				hosted.battle.forfeit(side)
				return
			if b.get_available_bytes() < 4:
				return
			var rqid: int = b.get_u32()
			if int(packet[1]) == MSG_UNDO:
				if hosted.battle.last_request(side) != null and hosted.battle.last_request(side).rqid == rqid:
					hosted.battle.undo(side)
				return
			hosted.battle.choose(side, TNetCodec.get_str8(b), rqid)
		MSG_SPECTATE:
			if b.get_available_bytes() < 4:
				return
			var hosted: HostBattle = _battles.get(_player_battle.get(b.get_u32(), -1))
			if hosted == null or hosted.peers.values().has(from) or hosted.spectators.has(from):
				return
			hosted.spectators.append(from)
			_send_start(from, hosted, SPECTATOR, 0, 0, 0)
			if not hosted.public_lines.is_empty():
				_send_events(from, hosted.id, hosted.public_lines)
		MSG_STOP_SPECTATING:
			if b.get_available_bytes() < 2:
				return
			var hosted: HostBattle = _battles.get(b.get_u16())
			if hosted != null:
				hosted.spectators.erase(from)


func _host_challenge(from: int, to: int, counter: int, format: int, team: String, foe_team: String = "", foe_name: String = "") -> void:
	var open: HostChallenge = HostChallenge.new()
	open.from = from
	open.to = to
	open.counter = counter
	open.format = format
	open.team = team
	open.partners = format == PARTNER_FORMAT
	open.foe_team = foe_team
	open.foe_name = foe_name.left(64)
	var key: int = challenge_key(from, counter)
	var foe_ok: bool = _team_ok(foe_team) if not foe_team.is_empty() else not partner_ai_team.strip_edges().is_empty()
	var format_ok: bool = (open.partners and foe_ok) or format < FORMATS.size()
	if to == from or not _is_player(to) or not format_ok or not _team_ok(team, open.partners) or _challenges.has(key):
		_send_closed(from, open, CLOSED_INVALID)
		return
	if _player_battle.has(from) or _player_battle.has(to):
		_send_closed(from, open, CLOSED_BUSY)
		return
	_challenges[key] = open
	var b: StreamPeerBuffer = _begin(MSG_INVITED if open.partners else MSG_CHALLENGED)
	b.put_u32(from)
	b.put_u16(counter)
	if not open.partners:
		b.put_u8(format)
	_to_peer(to, b.data_array)


func _host_accept(by: int, challenger: int, counter: int, team: String) -> void:
	var key: int = challenge_key(challenger, counter)
	var open: HostChallenge = _challenges.get(key)
	if open == null or open.to != by:
		return
	_challenges.erase(key)
	if not _team_ok(team, open.partners):
		_send_closed(by, open, CLOSED_INVALID)
		_send_closed(challenger, open, CLOSED_INVALID)
		return
	if _player_battle.has(by) or _player_battle.has(challenger):
		_send_closed(by, open, CLOSED_BUSY)
		_send_closed(challenger, open, CLOSED_BUSY)
		return
	var setup: TBattleSetup = TBattleSetup.new()
	var peers: Dictionary[String, int] = {}
	if open.partners:
		setup = TBattleSetup.team_vs_ai(open.team, team, open.foe_team if not open.foe_team.is_empty() else partner_ai_team,
			session.player_name_of(challenger), session.player_name_of(by), open.foe_name if not open.foe_team.is_empty() else partner_ai_name)
		setup.partner_team_size = partner_team_size
		setup.seats = {"p1a": TBattleSetup.Seat.REMOTE, "p1b": TBattleSetup.Seat.REMOTE, "p2": TBattleSetup.Seat.AI}
		peers = {"p1a": challenger, "p1b": by}
	else:
		setup.format = FORMATS[open.format]
		setup.teams = {"p1": open.team, "p2": team}
		setup.names = {"p1": session.player_name_of(challenger), "p2": session.player_name_of(by)}
		setup.seats = {"p1": TBattleSetup.Seat.REMOTE, "p2": TBattleSetup.Seat.REMOTE}
		peers = {"p1": challenger, "p2": by}
	var factory: Callable = backend_factory if backend_factory.is_valid() else TBattleSession.backend_factory
	var backend: TBattleBackend = factory.call() as TBattleBackend if factory.is_valid() else null
	var battle: TBattleSession = TBattleSession.new(setup, backend)
	if open.partners and partner_ai_factory.is_valid():
		battle.set_ai("p2", partner_ai_factory.call() as TBattleAI)
	_battle_counter = (_battle_counter % 0xffff) + 1
	var hosted: HostBattle = HostBattle.new()
	hosted.id = _battle_counter
	hosted.battle = battle
	hosted.peers = peers
	battle.side_events.connect(_on_side_events.bind(hosted.id))
	battle.public_events.connect(_on_public_events.bind(hosted.id))
	battle.side_request.connect(_on_side_request.bind(hosted.id))
	battle.side_rejected.connect(_on_side_rejected.bind(hosted.id))
	battle.waiting_changed.connect(_on_waiting_changed.bind(hosted.id))
	battle.ended.connect(_on_battle_ended.bind(hosted.id))
	if battle.start() != OK:
		_send_closed(by, open, CLOSED_INVALID)
		_send_closed(challenger, open, CLOSED_INVALID)
		return
	_battles[hosted.id] = hosted
	_player_battle[challenger] = hosted.id
	_player_battle[by] = hosted.id
	for other_key: int in _challenges.keys():
		var other: HostChallenge = _challenges[other_key]
		if other.from == by or other.from == challenger or other.to == by or other.to == challenger:
			_challenges.erase(other_key)
			_send_closed(other.from, other, CLOSED_BUSY)
			_send_closed(other.to, other, CLOSED_BUSY)
	if open.partners:
		_send_start(challenger, hosted, 0, 0, challenger, counter, 0, by)
		_send_start(by, hosted, 0, 0, challenger, counter, 1, challenger)
		return
	_send_start(challenger, hosted, 0, by, challenger, counter)
	_send_start(by, hosted, 1, challenger, challenger, counter)


func _team_ok(team: String, partner: bool = false) -> bool:
	if team.strip_edges().is_empty() or team.to_utf8_buffer().size() > max_team_bytes:
		return false
	return not partner or TBattleSetup.team_members(team).size() <= partner_team_size


func _send_closed(peer: int, open: HostChallenge, reason: int) -> void:
	var b: StreamPeerBuffer = _begin(MSG_CHALLENGE_CLOSED)
	b.put_u32(open.from)
	b.put_u16(open.counter)
	b.put_u32(open.to)
	b.put_u8(reason)
	_to_peer(peer, b.data_array)


func _send_start(peer: int, hosted: HostBattle, side_index: int, opponent: int, challenger: int, counter: int,
		slot: int = WHOLE_SIDE, partner: int = 0) -> void:
	var b: StreamPeerBuffer = _begin(MSG_BATTLE_START)
	b.put_u16(hosted.id)
	b.put_u8(FORMATS.find(hosted.battle.setup.format))
	b.put_u8(side_index)
	b.put_u32(opponent)
	b.put_u32(challenger)
	b.put_u16(counter)
	if slot != WHOLE_SIDE:
		b.put_u8(slot)
		b.put_u32(partner)
	_to_peer(peer, b.data_array)


func _send_events(peer: int, battle_id: int, lines: PackedStringArray) -> void:
	var b: StreamPeerBuffer = _begin(MSG_EVENTS)
	b.put_u16(battle_id)
	_put_blob(b, "\n".join(lines).to_utf8_buffer())
	_to_peer(peer, b.data_array)


func _lines(events: Array[TBattleEvent]) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for event: TBattleEvent in events:
		lines.append(event.line)
	return lines


func _on_side_events(side: String, events: Array[TBattleEvent], battle_id: int) -> void:
	var hosted: HostBattle = _battles.get(battle_id)
	if hosted != null and not events.is_empty() and hosted.peers.has(side):
		_send_events(hosted.peers[side], battle_id, _lines(events))


func _on_public_events(events: Array[TBattleEvent], battle_id: int) -> void:
	var hosted: HostBattle = _battles.get(battle_id)
	if hosted == null or events.is_empty():
		return
	var lines: PackedStringArray = _lines(events)
	hosted.public_lines.append_array(lines)
	for peer: int in hosted.spectators:
		_send_events(peer, battle_id, lines)


func _on_side_request(side: String, request: TBattleRequest, battle_id: int) -> void:
	var hosted: HostBattle = _battles.get(battle_id)
	if hosted == null or not hosted.peers.has(side):
		return
	var b: StreamPeerBuffer = _begin(MSG_REQUEST)
	b.put_u16(battle_id)
	_put_blob(b, JSON.stringify(request.raw).to_utf8_buffer())
	_to_peer(hosted.peers[side], b.data_array)


func _on_side_rejected(side: String, message: String, battle_id: int) -> void:
	var hosted: HostBattle = _battles.get(battle_id)
	if hosted == null or not hosted.peers.has(side):
		return
	var b: StreamPeerBuffer = _begin(MSG_REJECTED)
	b.put_u16(battle_id)
	_put_blob(b, message.to_utf8_buffer())
	_to_peer(hosted.peers[side], b.data_array)


func _on_waiting_changed(side: String, waiting: bool, battle_id: int) -> void:
	var hosted: HostBattle = _battles.get(battle_id)
	if hosted == null:
		return
	if waiting and choice_timeout_ticks > 0:
		hosted.deadlines[side] = session.tick + choice_timeout_ticks
	else:
		hosted.deadlines.erase(side)
	if side.length() != 3:
		return
	var b: StreamPeerBuffer = _begin(MSG_PARTNER_WAITING)
	b.put_u16(battle_id)
	b.put_u8(1 if waiting else 0)
	for other: String in hosted.peers.keys():
		if other != side and other.length() == 3:
			_to_peer(hosted.peers[other], b.data_array)


func _on_battle_ended(winner: String, reason: String, battle_id: int) -> void:
	var hosted: HostBattle = _battles.get(battle_id)
	if hosted == null:
		return
	_battles.erase(battle_id)
	var b: StreamPeerBuffer = _begin(MSG_END)
	b.put_u16(battle_id)
	b.put_u8(end_reason_code(reason))
	TNetCodec.put_str8(b, winner)
	for peer: int in hosted.peers.values():
		_player_battle.erase(peer)
		if _is_player(peer):
			_to_peer(peer, b.data_array)
	for peer: int in hosted.spectators:
		if _is_player(peer):
			_to_peer(peer, b.data_array)


func _on_client_packet(packet: PackedByteArray) -> void:
	if capture:
		received.append(packet)
	var b: StreamPeerBuffer = _reader(packet)
	match int(packet[1]):
		MSG_CHALLENGED:
			if b.get_available_bytes() < 7:
				return
			var challenger: int = b.get_u32()
			var counter: int = b.get_u16()
			var format: int = b.get_u8()
			if format >= FORMATS.size():
				return
			_incoming[challenge_key(challenger, counter)] = format
			challenged.emit(challenger, counter, FORMATS[format])
		MSG_INVITED:
			if b.get_available_bytes() < 6:
				return
			var inviter: int = b.get_u32()
			var counter: int = b.get_u16()
			_incoming[challenge_key(inviter, counter)] = PARTNER_FORMAT
			partner_invited.emit(inviter, counter)
		MSG_PARTNER_LEFT:
			var client: TBattleNetClient = _client_for(b)
			if client != null:
				client.partner_peer = 0
				client.set_partner_waiting(false)
				client.partner_left.emit()
		MSG_PARTNER_WAITING:
			var client: TBattleNetClient = _client_for(b)
			if client != null and b.get_available_bytes() >= 1:
				client.set_partner_waiting(b.get_u8() == 1)
		MSG_CHALLENGE_CLOSED:
			if b.get_available_bytes() < 11:
				return
			var challenger: int = b.get_u32()
			var counter: int = b.get_u16()
			var target: int = b.get_u32()
			var reason: String = CLOSED_REASONS.get(b.get_u8(), CLOSED_REASONS[CLOSED_INVALID])
			if challenger == session.local_peer_id():
				if _outgoing.erase(counter):
					challenge_closed.emit(target, counter, reason)
			elif _incoming.has(challenge_key(challenger, counter)) or reason != CLOSED_REASONS[CLOSED_CANCELLED]:
				_incoming.erase(challenge_key(challenger, counter))
				challenge_closed.emit(challenger, counter, reason)
		MSG_BATTLE_START:
			if b.get_available_bytes() < 14:
				return
			var battle_id: int = b.get_u16()
			var format: int = b.get_u8()
			var side_index: int = b.get_u8()
			var opponent: int = b.get_u32()
			var challenger: int = b.get_u32()
			var counter: int = b.get_u16()
			var slot: int = b.get_u8() if b.get_available_bytes() >= 1 else WHOLE_SIDE
			var partner: int = b.get_u32() if b.get_available_bytes() >= 4 else 0
			if format >= FORMATS.size() or _clients.has(battle_id):
				return
			if challenger == session.local_peer_id():
				_outgoing.erase(counter)
			else:
				_incoming.erase(challenge_key(challenger, counter))
			var side: String = TBattleSetup.SIDES[side_index] if side_index < TBattleSetup.SIDES.size() else ""
			if not side.is_empty() and slot < TBattleSetup.PARTNER_LETTERS.length():
				side += TBattleSetup.PARTNER_LETTERS[slot]
			var client: TBattleNetClient = TBattleNetClient.new(self, battle_id, side, FORMATS[format], opponent)
			client.partner_peer = partner
			_clients[battle_id] = client
			battle_started.emit(client)
		MSG_EVENTS:
			var client: TBattleNetClient = _client_for(b)
			if client == null:
				return
			var events: Array[TBattleEvent] = []
			for line: String in read_blob(b).get_string_from_utf8().split("\n", false):
				events.append(TBattleEvent.parse(line))
			client.events_received.emit(events)
		MSG_REQUEST:
			var client: TBattleNetClient = _client_for(b)
			if client == null or client.is_spectator():
				return
			var parsed: Variant = JSON.parse_string(read_blob(b).get_string_from_utf8())
			if not parsed is Dictionary:
				return
			var request: TBattleRequest = TBattleRequest.from_dict(client.side, parsed as Dictionary)
			client.last_request = request
			client.request_received.emit(request)
		MSG_REJECTED:
			var client: TBattleNetClient = _client_for(b)
			if client != null:
				client.choice_rejected.emit(read_blob(b).get_string_from_utf8())
		MSG_END:
			var client: TBattleNetClient = _client_for(b)
			if client == null or b.get_available_bytes() < 1:
				return
			var code: int = b.get_u8()
			var winner: String = TNetCodec.get_str8(b)
			_clients.erase(client.battle_id)
			client.finish(winner, END_REASONS[code] if code < END_REASONS.size() else "")


func _client_for(b: StreamPeerBuffer) -> TBattleNetClient:
	if b.get_available_bytes() < 2:
		return null
	return _clients.get(b.get_u16())


func _on_player_left(peer: int) -> void:
	if not session.is_host:
		return
	for key: int in _challenges.keys():
		var open: HostChallenge = _challenges[key]
		if open.from == peer or open.to == peer:
			_challenges.erase(key)
			_send_closed(open.to if open.from == peer else open.from, open, CLOSED_GONE)
	for hosted: HostBattle in _battles.values():
		hosted.spectators.erase(peer)
		var side: String = hosted.peers.find_key(peer) if hosted.peers.values().has(peer) else ""
		if side.is_empty():
			continue
		if side.length() == 3:
			_partner_left(hosted, side, peer)
		else:
			hosted.battle.forfeit(side, REASON_OPPONENT_LEFT)


func _partner_left(hosted: HostBattle, seat: String, peer: int) -> void:
	hosted.peers.erase(seat)
	hosted.deadlines.erase(seat)
	_player_battle.erase(peer)
	if hosted.peers.is_empty():
		hosted.battle.cancel()
		return
	hosted.battle.hand_to_ai(seat)
	var b: StreamPeerBuffer = _begin(MSG_PARTNER_LEFT)
	b.put_u16(hosted.id)
	for other: int in hosted.peers.values():
		_to_peer(other, b.data_array)


func _on_session_ended(_reason: String) -> void:
	_end_everything(REASON_HOST_LEFT)


func _end_everything(reason: String) -> void:
	for hosted: HostBattle in _battles.values():
		hosted.battle.cancel()
	_battles.clear()
	_player_battle.clear()
	_challenges.clear()
	_host_inbox.clear()
	_client_inbox.clear()
	_outgoing.clear()
	_incoming.clear()
	var clients: Array[TBattleNetClient] = []
	clients.assign(_clients.values())
	_clients.clear()
	for client: TBattleNetClient in clients:
		client.finish("", reason)
