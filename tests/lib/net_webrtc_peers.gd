extends TTest

const ROWS: PackedStringArray = [
	"##########",
	"#........#",
	"#........#",
	"#........#",
	"##########",
]
const GAME: String = "net_webrtc_test"
const TIMEOUT_MS: int = 20000


class RtcEnd:
	extends RefCounted
	var transport: TNetWebRtcTransport
	var session: TNetSession
	var sync: TNetWorldSync
	var world: TWorld
	var actor: TActor
	var controller: TPlayerController
	var codes: Array[String] = []

	func on_code(_peer_id: int, code: String) -> void:
		codes.append(code)


func run() -> void:
	if not TNetWebRtcTransport.is_supported():
		check(false, "webrtc-native is loaded")
		return
	var host: RtcEnd = _make_side()
	var guest: RtcEnd = _make_side()
	guest.actor.cell = Vector2i(4, 2)
	guest.world.place_actor(guest.actor, Vector2i(4, 2))
	var sides: Array[RtcEnd] = [host, guest]
	host.transport.peer_created.connect(func(p: MultiplayerPeer) -> void: host.session.host(p))
	check_eq(host.transport.host(), OK, "WebRTC host starts")
	check(host.session.is_online(), "host session is online")
	host.sync.set_local(host.world, "a", host.actor)
	guest.transport.peer_created.connect(func(p: MultiplayerPeer) -> void: guest.session.join(p))
	guest.session.started.connect(func() -> void: guest.sync.set_local(guest.world, "a", guest.actor))
	check_eq(guest.transport.join(), OK, "WebRTC joiner waits for a code")
	var invited: int = host.transport.invite()
	check(invited > 1, "host creates an invite")
	var offered: bool = _poll_until(sides, func() -> bool: return host.codes.size() == 1)
	check(offered, "host produces an invite code")
	if not offered:
		_close(sides)
		return
	print("net_webrtc_peers: invite code length %d" % host.codes[0].length())
	check_eq((guest.transport.signaling as TNetInviteSignaling).submit(host.codes[0]), OK, "joiner accepts the invite code")
	var answered: bool = _poll_until(sides, func() -> bool: return guest.codes.size() == 1)
	check(answered, "joiner produces an answer code")
	if not answered:
		_close(sides)
		return
	print("net_webrtc_peers: answer code length %d" % guest.codes[0].length())
	check_eq((host.transport.signaling as TNetInviteSignaling).submit(guest.codes[0]), OK, "host accepts the answer code")
	var joined: bool = _poll_until(sides, func() -> bool:
		return guest.session.is_online() and not guest.sync.is_waiting_snapshot() \
			and host.sync.remote_actor(invited) != null)
	check(joined, "joiner completes the handshake and gets its snapshot over WebRTC")
	if not joined:
		_close(sides)
		return
	check_eq(guest.session.local_peer_id(), invited, "joiner uses the invited peer id")
	check(guest.sync.remote_actor(TNetSession.AUTHORITY) != null, "joiner sees the host")
	check_eq(host.transport.open_invites(), 0, "the invite is used up")
	guest.world.face(guest.actor, TDir.RIGHT)
	guest.controller.set_input(TDir.RIGHT, false)
	_poll([guest])
	guest.controller.set_input(TDir.NONE, false)
	var stepped: bool = _poll_until(sides, func() -> bool:
		var a: TActor = host.sync.remote_actor(invited)
		return host.sync.intents_accepted == 1 and a != null and a.cell == Vector2i(5, 2) and not a.is_moving())
	check(stepped, "host accepts one step over WebRTC")
	check_eq(host.sync.intents_rejected, 0, "no intent rejected")
	guest.session.leave()
	guest.transport.close()
	var left: bool = _poll_until([host], func() -> bool: return host.session.players().size() == 1)
	check(left, "host notices the joiner leaving")
	_close(sides)


func _make_side() -> RtcEnd:
	var s: RtcEnd = RtcEnd.new()
	s.transport = TNetWebRtcTransport.new()
	s.transport.stun_servers = PackedStringArray()
	s.transport.game_id = GAME
	(s.transport.signaling as TNetInviteSignaling).code_ready.connect(s.on_code)
	s.session = TNetSession.new()
	s.session.game_id = GAME
	s.session.connect_timeout_ticks = 1000000
	s.session.peer_timeout_ticks = 1000000
	s.sync = TNetWorldSync.new(s.session)
	s.sync.snapshot_timeout_ticks = 0
	s.world = TWorld.new(TCoreFixtures.grid_from_rows(ROWS), 1)
	s.controller = TPlayerController.new()
	s.actor = TActor.new(Vector2i(1, 1), TDir.DOWN)
	s.actor.controller = s.controller
	s.world.add_actor(s.actor)
	return s


func _poll(sides: Array[RtcEnd]) -> void:
	for s: RtcEnd in sides:
		s.transport.poll()
		if s.session.is_active():
			s.session.poll()
		s.sync.pre_tick()
		s.world.tick()
	OS.delay_msec(1)


func _poll_until(sides: Array[RtcEnd], done: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		_poll(sides)
		if done.call():
			return true
	return false


func _close(sides: Array[RtcEnd]) -> void:
	for s: RtcEnd in sides:
		for c: Dictionary in s.session.started.get_connections():
			s.session.started.disconnect(c.callable)
		for c: Dictionary in s.transport.peer_created.get_connections():
			s.transport.peer_created.disconnect(c.callable)
		s.sync.dispose()
		s.session.leave()
		s.transport.close()
