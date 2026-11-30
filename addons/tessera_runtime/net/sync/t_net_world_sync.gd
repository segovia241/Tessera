class_name TNetWorldSync
extends RefCounted
## Replicates grid steps over a TNetSession. The authority (peer 1, a player host or a dedicated
## server) keeps one TWorld per map that has players (a room) and validates every step intent with
## TWorld.check_step, so players collide with each other with the same rules as NPCs. Clients start
## their own steps at once and send an intent; a rejected intent rolls the local player back to the
## authoritative cell. A map the authority cannot load is refused with MSG_REFUSE, and a client
## that gets no snapshot within snapshot_timeout_ticks gives up; both emit enter_failed. Remote players are TActors without a controller driven by force_step. Call
## pre_tick() once per tick before the worlds tick. Messages are fixed little-endian byte layouts,
## see docs/dev/NETWORKING.md.

signal player_spawned(peer_id: int, actor: TActor, world: TWorld)
signal player_despawned(peer_id: int, actor: TActor, world: TWorld)
signal local_rejected(cell: Vector2i, flags: int)
signal entered_map(map_id: String)
signal enter_failed(map_id: String, reason: String)

const MSG_ENTER: int = 1
const MSG_INTENT: int = 2
const MSG_SNAPSHOT: int = 3
const MSG_SPAWN: int = 4
const MSG_STEP: int = 5
const MSG_ACTOR_STEP: int = 6
const MSG_REJECT: int = 7
const MSG_LEAVE: int = 8
const MSG_PLACE: int = 9
const MSG_REFUSE: int = 10
const MSG_FACE: int = 11
const MSG_TURN: int = 12
const MSG_TALK: int = 13
const MSG_TALK_STATE: int = 14

const SIZE_INTENT: int = 13
const SIZE_STEP: int = 13
const SIZE_REJECT: int = 13
const SIZE_SPAWN: int = 14
const SIZE_LEAVE: int = 6
const SIZE_PLACE: int = 13
const SIZE_REFUSE: int = 4
const SIZE_FACE: int = 8
const SIZE_TURN: int = 4
const SIZE_TALK: int = 8
const SIZE_TALK_STATE: int = 7
const SIZE_ENTER_MIN: int = 12
const SIZE_SNAPSHOT_MIN: int = 14
const MAX_PLAYER_SIZE: int = 4
const DEFAULT_PLAYER_SPEEDS: PackedInt32Array = [TMotion.WALK_SLOW, TMotion.WALK, TMotion.RUN, TMotion.FAST,
	TMotion.JUMP_FAR, TMotion.HOP, TMotion.IN_PLACE_SLOW, TMotion.IN_PLACE, TMotion.IN_PLACE_FAST]

const FLAG_SWIMMING: int = 1
const ELEVATION_SHIFT: int = 4
const ELEVATION_MASK: int = 0xF0

const PLACE_PLAYER: int = 0
const PLACE_ACTOR: int = 1

const TALK_END: int = 0
const TALK_BEGIN: int = 1
const TALK_REFUSED: int = 0
const TALK_READY: int = 1

const REFUSE_UNKNOWN_MAP: int = 1
const REFUSE_NO_SPACE: int = 2

const NO_CELL: Vector2i = Vector2i(-32768, -32768)


class Room:
	extends RefCounted
	var map_id: String = ""
	var world: TWorld
	var local: bool = false
	var players: Dictionary[int, TActor] = {}
	var owners: Dictionary[int, int] = {}
	var step_handler: Callable
	var turn_handler: Callable
	var talk_started_handler: Callable
	var talk_ended_handler: Callable
	var idle_since: int = 0


var session: TNetSession
var replicate_npcs: bool = true
## The other players are ghosts (`TActor.ghost`) in every world: on the authority their steps are
## checked against the map only, and on each game they never block its characters.
var ghost_players: bool = false
var spawn_search_radius: int = 8
var map_loader: Callable
var snapshot_timeout_ticks: int = 600
var last_enter_failure: String = ""
var player_speeds: PackedInt32Array = DEFAULT_PLAYER_SPEEDS.duplicate()
var max_held_intents: int = 4
var room_keep_ticks: int = 1800
var max_idle_rooms: int = 4
var entry_points: Dictionary[String, Array] = {}
var entry_radius: int = 0
var restrict_join_entry: bool = false
var intents_accepted: int = 0
var intents_rejected: int = 0

var _rooms: Dictionary[String, Room] = {}
var _idle_rooms: Dictionary[String, Room] = {}
var _held_queue: Array[PackedByteArray] = []
var _held_peers: PackedInt32Array = PackedInt32Array()
var _peer_room: Dictionary[int, Room] = {}
var _epochs: Dictionary[int, int] = {}
var _serials: Dictionary[int, int] = {}
var _entered: Dictionary[int, bool] = {}
var _local_room: Room
var _intent_queue: Array[PackedByteArray] = []
var _intent_peers: PackedInt32Array = PackedInt32Array()
var _intent_order: Array[int] = []

var _world: TWorld
var _map_id: String = ""
var _local_actor: TActor
var _remote: Dictionary[int, TActor] = {}
var _remote_ids: Dictionary[int, int] = {}
var _paused: Array[TActor] = []
var _serial: int = 0
var _epoch: int = 0
var _seq: int = 0
var _waiting: bool = false
var _wait_start: int = 0
var _applying: bool = false
var _rule_world: TWorld
var _rule_saved: bool = true
var _rule_pause_all: bool = true
var _talk_remote: Callable
var _talk_world: TWorld
var _peer_ending: int = 0

var _intent_buf: PackedByteArray = PackedByteArray()
var _step_buf: PackedByteArray = PackedByteArray()
var _reject_buf: PackedByteArray = PackedByteArray()
var _spawn_buf: PackedByteArray = PackedByteArray()
var _leave_buf: PackedByteArray = PackedByteArray()
var _place_buf: PackedByteArray = PackedByteArray()
var _refuse_buf: PackedByteArray = PackedByteArray()
var _face_buf: PackedByteArray = PackedByteArray()
var _turn_buf: PackedByteArray = PackedByteArray()
var _talk_buf: PackedByteArray = PackedByteArray()
var _talk_state_buf: PackedByteArray = PackedByteArray()


func _init(p_session: TNetSession) -> void:
	session = p_session
	_intent_buf.resize(SIZE_INTENT)
	_step_buf.resize(SIZE_STEP)
	_reject_buf.resize(SIZE_REJECT)
	_spawn_buf.resize(SIZE_SPAWN)
	_leave_buf.resize(SIZE_LEAVE)
	_place_buf.resize(SIZE_PLACE)
	_refuse_buf.resize(SIZE_REFUSE)
	_face_buf.resize(SIZE_FACE)
	_turn_buf.resize(SIZE_TURN)
	_talk_buf.resize(SIZE_TALK)
	_talk_state_buf.resize(SIZE_TALK_STATE)
	for b: PackedByteArray in [_intent_buf, _step_buf, _reject_buf, _spawn_buf, _leave_buf, _place_buf, _refuse_buf, _face_buf, _turn_buf, _talk_buf, _talk_state_buf]:
		b[0] = TNetSession.CHANNEL_WORLD
	_intent_buf[1] = MSG_INTENT
	_reject_buf[1] = MSG_REJECT
	_spawn_buf[1] = MSG_SPAWN
	_leave_buf[1] = MSG_LEAVE
	_place_buf[1] = MSG_PLACE
	_refuse_buf[1] = MSG_REFUSE
	_face_buf[1] = MSG_FACE
	_turn_buf[1] = MSG_TURN
	_talk_buf[1] = MSG_TALK
	_talk_state_buf[1] = MSG_TALK_STATE
	_talk_remote = _on_talk_request
	session.register_channel(TNetSession.CHANNEL_WORLD, _on_packet)
	session.player_left.connect(_on_player_left)
	session.ended.connect(_on_session_ended)


func dispose() -> void:
	stop()
	session.unregister_channel(TNetSession.CHANNEL_WORLD)
	if session.player_left.is_connected(_on_player_left):
		session.player_left.disconnect(_on_player_left)
	if session.ended.is_connected(_on_session_ended):
		session.ended.disconnect(_on_session_ended)


func is_authority() -> bool:
	return session.is_host


func local_world() -> TWorld:
	return _world


func local_actor() -> TActor:
	return _local_actor


func map_id() -> String:
	return _map_id


func remote_actor(peer_id: int) -> TActor:
	if is_authority():
		var room: Room = _peer_room.get(peer_id)
		return room.players.get(peer_id) if room != null else null
	return _remote.get(peer_id)


func remote_peers() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if is_authority():
		if _local_room != null:
			for id: int in _local_room.players:
				if id != TNetSession.AUTHORITY:
					out.append(id)
	else:
		for id: int in _remote:
			out.append(id)
	return out


func room_world(p_map_id: String) -> TWorld:
	var room: Room = _rooms.get(p_map_id)
	return room.world if room != null else null


func room_ids() -> PackedStringArray:
	return PackedStringArray(_rooms.keys())


func peer_map(peer_id: int) -> String:
	var room: Room = _peer_room.get(peer_id)
	return room.map_id if room != null else ""


func is_waiting_snapshot() -> bool:
	return _waiting


func set_local(world: TWorld, p_map_id: String, actor: TActor) -> void:
	if actor != null:
		actor.is_player = true
	if is_authority():
		_set_local_authority(world, p_map_id, actor)
	else:
		_set_local_client(world, p_map_id, actor)


static func refuse_key(code: int) -> String:
	match code:
		REFUSE_UNKNOWN_MAP:
			return "NET_REFUSE_UNKNOWN_MAP"
		REFUSE_NO_SPACE:
			return "NET_REFUSE_NO_SPACE"
	return "NET_REFUSE_MAP"


static func refuse_text(code: int, p_map_id: String) -> String:
	return String(TranslationServer.translate(refuse_key(code))).format({"map": p_map_id})


func set_entry_points(p_map_id: String, cells: Array[Vector2i]) -> void:
	if cells.is_empty():
		entry_points.erase(p_map_id)
	else:
		entry_points[p_map_id] = cells.duplicate()


func entry_cell_for(p_map_id: String, requested: Vector2i) -> Vector2i:
	var cells: Array = entry_points.get(p_map_id, [])
	if cells.is_empty():
		return requested
	var best: Vector2i = cells[0]
	var best_distance: int = 0x7FFFFFFF
	for c: Vector2i in cells:
		var d: int = maxi(absi(c.x - requested.x), absi(c.y - requested.y))
		if d <= entry_radius:
			return requested
		if d < best_distance:
			best_distance = d
			best = c
	return best


func pre_tick() -> void:
	if not is_authority():
		if _waiting and snapshot_timeout_ticks > 0 and session.is_online() \
				and session.tick - _wait_start > snapshot_timeout_ticks:
			_abandon_enter("NET_REASON_NO_MAP_STATE")
		return
	if not _intent_queue.is_empty():
		_process_intents()
	for id: String in _rooms:
		var room: Room = _rooms[id]
		if not room.local:
			room.world.tick()
	if not _idle_rooms.is_empty():
		for id: String in _idle_rooms:
			if session.tick - _idle_rooms[id].idle_since > room_keep_ticks:
				_drop_idle_room(id)
				break


func teleport_actor(actor: TActor, cell: Vector2i, facing: int = TDir.NONE) -> void:
	if not is_authority():
		return
	var room: Room = null
	for id: String in _rooms:
		if _rooms[id].world.get_actor(actor.id) == actor:
			room = _rooms[id]
			break
	if room == null:
		return
	room.world.place_actor(actor, cell, facing)
	var owner: int = room.owners.get(actor.id, 0)
	if owner > TNetSession.AUTHORITY:
		_bump_epoch(owner)
		_send_reject(owner, actor, 0, TCollision.NONE)
	_place_buf[2] = PLACE_PLAYER if owner > 0 else PLACE_ACTOR
	_place_buf.encode_u32(3, owner if owner > 0 else actor.id)
	_place_buf.encode_s16(7, actor.cell.x)
	_place_buf.encode_s16(9, actor.cell.y)
	_place_buf[11] = actor.facing
	_place_buf[12] = state_flags(actor)
	_broadcast_room(room, _place_buf, owner)


func stop() -> void:
	for id: String in _rooms.keys():
		var room: Room = _rooms[id]
		for peer: int in room.players.keys():
			if peer != TNetSession.AUTHORITY:
				_despawn_from_room(room, peer)
		_detach_room(room)
	_rooms.clear()
	for id: String in _idle_rooms:
		_detach_room(_idle_rooms[id])
	_idle_rooms.clear()
	_held_queue.clear()
	_held_peers.clear()
	_peer_room.clear()
	_epochs.clear()
	_serials.clear()
	_entered.clear()
	_local_room = null
	_intent_queue.clear()
	_intent_peers.clear()
	for peer: int in _remote.keys():
		_despawn_remote(peer)
	_resume_paused()
	if _world != null and _world.step_started.is_connected(_on_local_step):
		_world.step_started.disconnect(_on_local_step)
		_world.turned.disconnect(_on_local_turn)
	if _local_actor != null and _local_actor.controller != null:
		_local_actor.controller.paused = false
	_restore_rules()
	_clear_talk_remote()
	_world = null
	_local_actor = null
	_map_id = ""
	_waiting = false


func _apply_rules(world: TWorld, local: bool) -> void:
	if world == null:
		return
	if local and _rule_world != world:
		_restore_rules()
		_rule_world = world
		_rule_saved = world.players_pass_through
		_rule_pause_all = world.get_talks().pause_all
	world.players_pass_through = session.players_pass_through
	world.get_talks().pause_all = false


func _restore_rules() -> void:
	if _rule_world != null:
		_rule_world.players_pass_through = _rule_saved
		_rule_world.get_talks().pause_all = _rule_pause_all
	_rule_world = null


func _set_local_authority(world: TWorld, p_map_id: String, actor: TActor) -> void:
	var old: Room = _local_room
	if old != null and old.world == world and old.map_id == p_map_id:
		_set_host_actor(old, actor)
		return
	if old != null:
		_release_local_room(old)
	_world = world
	_map_id = p_map_id
	_local_actor = actor
	if _idle_rooms.has(p_map_id):
		_drop_idle_room(p_map_id)
	var room: Room = _rooms.get(p_map_id)
	if room != null:
		_adopt_world(room, world)
	else:
		room = _make_room(p_map_id, world)
	room.local = true
	_local_room = room
	_set_host_actor(room, actor)
	entered_map.emit(p_map_id)


func _set_host_actor(room: Room, actor: TActor) -> void:
	var previous: TActor = room.players.get(TNetSession.AUTHORITY)
	if previous != null:
		room.owners.erase(previous.id)
		room.players.erase(TNetSession.AUTHORITY)
	_local_actor = actor
	if actor == null or session.dedicated:
		return
	room.players[TNetSession.AUTHORITY] = actor
	room.owners[actor.id] = TNetSession.AUTHORITY
	if previous == null:
		_send_spawn_to_room(room, TNetSession.AUTHORITY, actor)


func _release_local_room(room: Room) -> void:
	var host_actor: TActor = room.players.get(TNetSession.AUTHORITY)
	if host_actor != null:
		room.players.erase(TNetSession.AUTHORITY)
		room.owners.erase(host_actor.id)
		_leave_buf.encode_u32(2, TNetSession.AUTHORITY)
		_broadcast_room(room, _leave_buf, 0)
	room.local = false
	_local_room = null
	_restore_rules()
	_world = null
	_local_actor = null
	if room.players.is_empty():
		_close_room(room)
		return
	var fresh: TWorld = _load_world(room.map_id)
	if fresh != null:
		_adopt_world(room, fresh)


func _adopt_world(room: Room, world: TWorld) -> void:
	if room.world == world:
		return
	var old_world: TWorld = room.world
	var moved: Dictionary[int, TActor] = {}
	for peer: int in room.players:
		var old_actor: TActor = room.players[peer]
		var a: TActor = TActor.new(old_actor.cell if not old_actor.is_moving() else old_actor.motion_to, old_actor.facing)
		a.is_player = true
		a.ghost = old_actor.ghost
		a.size = old_actor.size
		a.swimming = old_actor.swimming
		a.elevation = old_actor.elevation
		moved[peer] = a
	for peer: int in room.players:
		if peer != TNetSession.AUTHORITY:
			var old_actor: TActor = room.players[peer]
			old_world.remove_actor(old_actor.id)
			player_despawned.emit(peer, old_actor, old_world)
	_detach_room(room)
	room.world = world
	room.players.clear()
	room.owners.clear()
	_attach_room(room)
	var refused: Array[int] = []
	for peer: int in moved:
		if peer == TNetSession.AUTHORITY:
			continue
		var a: TActor = moved[peer]
		a.cell = _find_free(world, a.cell, a.size, null, a.swimming, a.elevation)
		if a.cell == NO_CELL:
			refused.append(peer)
			continue
		a.previous_cell = a.cell
		a.home_cell = a.cell
		world.add_actor(a)
		room.players[peer] = a
		room.owners[a.id] = peer
		player_spawned.emit(peer, a, world)
	for peer: int in refused:
		_peer_room.erase(peer)
		_send_refuse(peer, REFUSE_NO_SPACE)
	for peer: int in room.players:
		_bump_epoch(peer)
		_send_snapshot(peer, room)


func _make_room(p_map_id: String, world: TWorld) -> Room:
	var room: Room = Room.new()
	room.map_id = p_map_id
	room.world = world
	_attach_room(room)
	_rooms[p_map_id] = room
	return room


func _attach_room(room: Room) -> void:
	_apply_rules(room.world, room.world == _world)
	room.step_handler = _on_room_step.bind(room)
	room.turn_handler = _on_room_turn.bind(room)
	room.world.step_started.connect(room.step_handler)
	room.world.turned.connect(room.turn_handler)
	room.talk_started_handler = _on_room_talk_started.bind(room)
	room.talk_ended_handler = _on_room_talk_ended.bind(room)
	room.world.get_talks().started.connect(room.talk_started_handler)
	room.world.get_talks().ended.connect(room.talk_ended_handler)


func _detach_room(room: Room) -> void:
	if room.world != null and room.step_handler.is_valid() and room.world.step_started.is_connected(room.step_handler):
		room.world.step_started.disconnect(room.step_handler)
	if room.world != null and room.turn_handler.is_valid() and room.world.turned.is_connected(room.turn_handler):
		room.world.turned.disconnect(room.turn_handler)
	if room.world != null and room.talk_started_handler.is_valid():
		var talks: TTalk = room.world.get_talks()
		if talks.started.is_connected(room.talk_started_handler):
			talks.started.disconnect(room.talk_started_handler)
		if talks.ended.is_connected(room.talk_ended_handler):
			talks.ended.disconnect(room.talk_ended_handler)
	room.step_handler = Callable()
	room.turn_handler = Callable()
	room.talk_started_handler = Callable()
	room.talk_ended_handler = Callable()


func _close_room(room: Room) -> void:
	_rooms.erase(room.map_id)
	if room.local or room.world == null or max_idle_rooms <= 0:
		_detach_room(room)
		return
	while _idle_rooms.size() >= max_idle_rooms:
		var oldest: String = ""
		for id: String in _idle_rooms:
			if oldest.is_empty() or _idle_rooms[id].idle_since < _idle_rooms[oldest].idle_since:
				oldest = id
		_drop_idle_room(oldest)
	room.idle_since = session.tick
	_idle_rooms[room.map_id] = room


func _drop_idle_room(p_map_id: String) -> void:
	var room: Room = _idle_rooms.get(p_map_id)
	_idle_rooms.erase(p_map_id)
	if room != null:
		_detach_room(room)


func idle_room_ids() -> PackedStringArray:
	return PackedStringArray(_idle_rooms.keys())


func _load_world(p_map_id: String) -> TWorld:
	if not map_loader.is_valid():
		return null
	var w: Variant = map_loader.call(p_map_id)
	return w as TWorld


func _room_for(p_map_id: String) -> Room:
	var room: Room = _rooms.get(p_map_id)
	if room != null:
		return room
	room = _idle_rooms.get(p_map_id)
	if room != null:
		_idle_rooms.erase(p_map_id)
		_rooms[p_map_id] = room
		return room
	var world: TWorld = _load_world(p_map_id)
	if world == null:
		return null
	return _make_room(p_map_id, world)


func _set_local_client(world: TWorld, p_map_id: String, actor: TActor) -> void:
	for peer: int in _remote.keys():
		_despawn_remote(peer)
	_resume_paused()
	if _world != null and _world != world and _world.step_started.is_connected(_on_local_step):
		_world.step_started.disconnect(_on_local_step)
		_world.turned.disconnect(_on_local_turn)
	if _local_actor != null and _local_actor != actor and _local_actor.controller != null:
		_local_actor.controller.paused = false
	if _talk_world != world:
		_clear_talk_remote()
	_world = world
	_map_id = p_map_id
	_local_actor = actor
	if not world.step_started.is_connected(_on_local_step):
		world.step_started.connect(_on_local_step)
		world.turned.connect(_on_local_turn)
	_apply_rules(world, true)
	if replicate_npcs:
		_talk_world = world
		world.get_talks().set_remote(_talk_remote)
	_serial = (_serial + 1) & 0xFF
	_waiting = true
	_wait_start = session.tick
	if actor != null and actor.controller != null:
		actor.controller.paused = true
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(TNetSession.CHANNEL_WORLD)
	b.put_u8(MSG_ENTER)
	b.put_u8(_serial)
	var cell: Vector2i = actor.cell if actor != null else Vector2i.ZERO
	b.put_16(cell.x)
	b.put_16(cell.y)
	b.put_u8(actor.facing if actor != null else TDir.DOWN)
	b.put_u8(actor.size.x if actor != null else 1)
	b.put_u8(actor.size.y if actor != null else 1)
	b.put_u8(state_flags(actor) if actor != null else 0)
	TNetCodec.put_str8(b, p_map_id)
	session.send_to_authority(b.data_array)


func _on_packet(from: int, packet: PackedByteArray) -> void:
	if packet.size() < 2:
		return
	var kind: int = packet[1]
	if is_authority():
		match kind:
			MSG_INTENT:
				if packet.size() >= SIZE_INTENT:
					_intent_queue.append(packet)
					_intent_peers.append(from)
			MSG_TURN:
				if packet.size() >= SIZE_TURN:
					_intent_queue.append(packet)
					_intent_peers.append(from)
			MSG_TALK:
				if packet.size() >= SIZE_TALK:
					_intent_queue.append(packet)
					_intent_peers.append(from)
			MSG_ENTER:
				_on_enter(from, packet)
		return
	if from != TNetSession.AUTHORITY or _world == null:
		return
	match kind:
		MSG_SNAPSHOT:
			_on_snapshot(packet)
		MSG_FACE:
			if not _waiting and packet.size() >= SIZE_FACE:
				_on_face(packet)
		MSG_REFUSE:
			if _waiting and packet.size() >= SIZE_REFUSE and packet[2] == _serial:
				_abandon_enter(refuse_key(packet[3]), {"map": _map_id})
		MSG_STEP:
			if not _waiting and packet.size() >= SIZE_STEP:
				var actor: TActor = _remote.get(packet.decode_u32(2))
				if actor != null:
					_apply_step(_world, actor, packet)
		MSG_ACTOR_STEP:
			if not _waiting and packet.size() >= SIZE_STEP:
				var actor: TActor = _world.get_actor(packet.decode_u32(2))
				if actor != null and actor != _local_actor and not _is_remote(actor) and not actor.follower:
					_apply_step(_world, actor, packet)
		MSG_REJECT:
			if not _waiting and packet.size() >= SIZE_REJECT:
				_on_reject(packet)
		MSG_SPAWN:
			if not _waiting and packet.size() >= SIZE_SPAWN:
				_on_spawn(packet)
		MSG_LEAVE:
			if not _waiting and packet.size() >= SIZE_LEAVE:
				_despawn_remote(packet.decode_u32(2))
		MSG_PLACE:
			if not _waiting and packet.size() >= SIZE_PLACE:
				_on_place(packet)
		MSG_TALK_STATE:
			if packet.size() >= SIZE_TALK_STATE:
				_on_talk_state(packet)


func _is_remote(actor: TActor) -> bool:
	return _remote_ids.has(actor.id)


static func state_flags(actor: TActor) -> int:
	var flags: int = FLAG_SWIMMING if actor.swimming else 0
	return flags | (clampi(actor.elevation, 0, 15) << ELEVATION_SHIFT)


func _apply_state(world: TWorld, actor: TActor, flags: int) -> void:
	actor.swimming = (flags & FLAG_SWIMMING) != 0
	if world.grid.elevation_at(actor.cell) != TMapGrid.ELEVATION_MULTI_LEVEL:
		return
	actor.elevation = (flags & ELEVATION_MASK) >> ELEVATION_SHIFT
	if actor.elevation != TMapGrid.ELEVATION_TRANSITION:
		actor.draw_elevation = actor.elevation


func _apply_step(world: TWorld, actor: TActor, packet: PackedByteArray) -> void:
	var from: Vector2i = Vector2i(packet.decode_s16(6), packet.decode_s16(8))
	var dir: int = packet[10]
	var speed: int = packet[11]
	var at: Vector2i = actor.motion_to if actor.is_moving() else actor.cell
	if at != from:
		world.place_actor(actor, from, actor.facing)
		_apply_state(world, actor, packet[12])
	_applying = true
	world.force_step(actor, dir, speed)
	_applying = false


func _on_local_turn(actor: TActor, dir: int) -> void:
	if _applying or _waiting or actor != _local_actor or is_authority():
		return
	_turn_buf[2] = _epoch
	_turn_buf[3] = dir
	session.send_to_authority(_turn_buf)


func _on_local_step(actor: TActor, from: Vector2i, dir: int, speed: int) -> void:
	if _applying or _waiting or actor != _local_actor or is_authority():
		return
	_seq = (_seq + 1) & 0xFFFF
	_intent_buf[2] = _epoch
	_intent_buf.encode_u16(3, _seq)
	_intent_buf.encode_u16(5, _world.frame & 0xFFFF)
	_intent_buf.encode_s16(7, from.x)
	_intent_buf.encode_s16(9, from.y)
	_intent_buf[11] = dir
	_intent_buf[12] = speed
	session.send_to_authority(_intent_buf)


func _on_face(packet: PackedByteArray) -> void:
	var id: int = packet.decode_u32(3)
	var actor: TActor = _remote.get(id) if packet[2] == PLACE_PLAYER else _world.get_actor(id)
	if actor == null or actor == _local_actor or (packet[2] == PLACE_ACTOR and _is_remote(actor)):
		return
	_world.face(actor, packet[7])


func _on_snapshot(packet: PackedByteArray) -> void:
	if packet.size() < SIZE_SNAPSHOT_MIN:
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(2)
	if b.get_u8() != _serial or _world == null:
		return
	for peer: int in _remote.keys():
		_despawn_remote(peer)
	_resume_paused()
	_epoch = b.get_u8()
	var cell: Vector2i = Vector2i(b.get_16(), b.get_16())
	var facing: int = b.get_u8()
	var state: int = b.get_u8()
	if _local_actor != null:
		_world.place_actor(_local_actor, cell, facing)
		_apply_state(_world, _local_actor, state)
	var players: int = b.get_u16()
	for i: int in players:
		var peer: int = b.get_u32()
		var pc: Vector2i = Vector2i(b.get_16(), b.get_16())
		var pf: int = b.get_u8()
		var size: Vector2i = Vector2i(b.get_u8(), b.get_u8())
		var flags: int = b.get_u8()
		_spawn_remote(peer, pc, pf, size, flags)
	var actors: int = b.get_u16()
	for i: int in actors:
		var id: int = b.get_u32()
		var ac: Vector2i = Vector2i(b.get_16(), b.get_16())
		var af: int = b.get_u8()
		var astate: int = b.get_u8()
		var a: TActor = _world.get_actor(id)
		if a != null and a != _local_actor and not _is_remote(a) and not a.follower:
			_world.place_actor(a, ac, af)
			_apply_state(_world, a, astate)
	if replicate_npcs:
		for a: TActor in _world.get_actors():
			if a != _local_actor and a.controller != null and not a.controller.paused:
				a.controller.paused = true
				_paused.append(a)
	_waiting = false
	if _local_actor != null and _local_actor.controller != null:
		_local_actor.controller.paused = false
	var talk: TTalkSession = _world.get_talks().session_for(_local_actor) if _local_actor != null else null
	if talk != null and talk.remote:
		_send_talk(TALK_BEGIN, talk.target.id)
	entered_map.emit(_map_id)


func _abandon_enter(reason_key: String, args: Dictionary = {}) -> void:
	var failed_map: String = _map_id
	last_enter_failure = reason_key
	_waiting = false
	if _world != null and _world.step_started.is_connected(_on_local_step):
		_world.step_started.disconnect(_on_local_step)
		_world.turned.disconnect(_on_local_turn)
	if _local_actor != null and _local_actor.controller != null:
		_local_actor.controller.paused = false
	_restore_rules()
	_clear_talk_remote()
	_world = null
	_local_actor = null
	_map_id = ""
	enter_failed.emit(failed_map, String(TranslationServer.translate(reason_key)).format(args))


func _on_reject(packet: PackedByteArray) -> void:
	_epoch = packet[2]
	var cell: Vector2i = Vector2i(packet.decode_s16(5), packet.decode_s16(7))
	var facing: int = packet[9]
	var flags: int = packet.decode_u16(10)
	if _local_actor != null:
		_world.place_actor(_local_actor, cell, facing)
		_apply_state(_world, _local_actor, packet[12])
	local_rejected.emit(cell, flags)


func _on_spawn(packet: PackedByteArray) -> void:
	var peer: int = packet.decode_u32(2)
	if peer == session.local_peer_id():
		return
	var cell: Vector2i = Vector2i(packet.decode_s16(6), packet.decode_s16(8))
	var facing: int = packet[10]
	var size: Vector2i = Vector2i(packet[11], packet[12])
	var existing: TActor = _remote.get(peer)
	if existing != null:
		_world.place_actor(existing, cell, facing)
		_apply_state(_world, existing, packet[13])
		return
	_spawn_remote(peer, cell, facing, size, packet[13])


func _on_place(packet: PackedByteArray) -> void:
	var kind: int = packet[2]
	var id: int = packet.decode_u32(3)
	var cell: Vector2i = Vector2i(packet.decode_s16(7), packet.decode_s16(9))
	var facing: int = packet[11]
	var actor: TActor = _remote.get(id) if kind == PLACE_PLAYER else _world.get_actor(id)
	if actor != null and actor != _local_actor:
		_world.place_actor(actor, cell, facing)
		_apply_state(_world, actor, packet[12])


func _spawn_remote(peer: int, cell: Vector2i, facing: int, size: Vector2i, flags: int) -> void:
	if peer == session.local_peer_id() or _world == null:
		return
	var a: TActor = TActor.new(cell, facing)
	a.is_player = true
	a.ghost = ghost_players
	a.size = Vector2i(maxi(size.x, 1), maxi(size.y, 1))
	_world.add_actor(a)
	_apply_state(_world, a, flags)
	_remote[peer] = a
	_remote_ids[a.id] = peer
	player_spawned.emit(peer, a, _world)


func _despawn_remote(peer: int) -> void:
	var a: TActor = _remote.get(peer)
	if a == null:
		return
	_remote.erase(peer)
	_remote_ids.erase(a.id)
	if _world != null:
		_world.remove_actor(a.id)
	player_despawned.emit(peer, a, _world)


func _resume_paused() -> void:
	for a: TActor in _paused:
		if a.controller != null:
			a.controller.paused = false
	_paused.clear()


func _on_enter(peer: int, packet: PackedByteArray) -> void:
	if packet.size() < SIZE_ENTER_MIN or packet.size() < SIZE_ENTER_MIN + packet[SIZE_ENTER_MIN - 1]:
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(2)
	var serial: int = b.get_u8()
	var cell: Vector2i = Vector2i(b.get_16(), b.get_16())
	var facing: int = b.get_u8()
	var size: Vector2i = _player_size(Vector2i(b.get_u8(), b.get_u8()))
	var flags: int = b.get_u8()
	var target_map: String = TNetCodec.get_str8(b)
	_serials[peer] = serial
	var old: Room = _peer_room.get(peer)
	var room: Room = _room_for(target_map)
	if old != null and old != room:
		_despawn_from_room(old, peer)
		_leave_buf.encode_u32(2, peer)
		_broadcast_room(old, _leave_buf, peer)
		if old.players.is_empty() and not old.local:
			_close_room(old)
	if room == null:
		_peer_room.erase(peer)
		_send_refuse(peer, REFUSE_UNKNOWN_MAP)
		return
	var actor: TActor = room.players.get(peer)
	if actor != null:
		_bump_epoch(peer)
		_peer_room[peer] = room
		_send_snapshot(peer, room)
		return
	if _entered.has(peer) or restrict_join_entry:
		cell = entry_cell_for(target_map, cell)
	var claimed_elevation: int = (flags & ELEVATION_MASK) >> ELEVATION_SHIFT
	var ref_data: int = room.world.grid.elevation_at(cell)
	if ref_data == TMapGrid.ELEVATION_MULTI_LEVEL:
		ref_data = claimed_elevation
	var spawn: Vector2i = _find_free(room.world, cell, size, null, (flags & FLAG_SWIMMING) != 0, ref_data)
	if spawn == NO_CELL:
		_peer_room.erase(peer)
		if room.players.is_empty() and not room.local:
			_close_room(room)
		_send_refuse(peer, REFUSE_NO_SPACE)
		return
	_bump_epoch(peer)
	actor = TActor.new(spawn, facing if TDir.is_valid(facing) else TDir.DOWN)
	actor.is_player = true
	actor.ghost = ghost_players
	actor.size = size
	actor.swimming = (flags & FLAG_SWIMMING) != 0 and room.world.grid.is_water(spawn)
	if spawn == cell and room.world.grid.elevation_at(spawn) == TMapGrid.ELEVATION_MULTI_LEVEL:
		actor.elevation = claimed_elevation
	room.world.add_actor(actor)
	room.players[peer] = actor
	room.owners[actor.id] = peer
	player_spawned.emit(peer, actor, room.world)
	_peer_room[peer] = room
	_entered[peer] = true
	_send_snapshot(peer, room)
	_send_spawn_to_room(room, peer, actor)


func _send_refuse(peer: int, code: int) -> void:
	_refuse_buf[2] = _serials.get(peer, 0)
	_refuse_buf[3] = code
	session.send(peer, _refuse_buf)


func _player_size(claimed: Vector2i) -> Vector2i:
	if _local_actor != null:
		return _local_actor.size
	return Vector2i(clampi(claimed.x, 1, MAX_PLAYER_SIZE), clampi(claimed.y, 1, MAX_PLAYER_SIZE))


func _send_spawn_to_room(room: Room, peer: int, actor: TActor) -> void:
	_spawn_buf.encode_u32(2, peer)
	_spawn_buf.encode_s16(6, actor.cell.x if not actor.is_moving() else actor.motion_to.x)
	_spawn_buf.encode_s16(8, actor.cell.y if not actor.is_moving() else actor.motion_to.y)
	_spawn_buf[10] = actor.facing
	_spawn_buf[11] = actor.size.x
	_spawn_buf[12] = actor.size.y
	_spawn_buf[13] = state_flags(actor)
	_broadcast_room(room, _spawn_buf, peer)


func _send_snapshot(peer: int, room: Room) -> void:
	if peer == TNetSession.AUTHORITY:
		return
	var actor: TActor = room.players.get(peer)
	if actor == null:
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(TNetSession.CHANNEL_WORLD)
	b.put_u8(MSG_SNAPSHOT)
	b.put_u8(_serials.get(peer, 0))
	b.put_u8(_epochs.get(peer, 0))
	var own: Vector2i = actor.motion_to if actor.is_moving() else actor.cell
	b.put_16(own.x)
	b.put_16(own.y)
	b.put_u8(actor.facing)
	b.put_u8(state_flags(actor))
	b.put_u16(room.players.size() - 1)
	for id: int in room.players:
		if id == peer:
			continue
		var p: TActor = room.players[id]
		var c: Vector2i = p.motion_to if p.is_moving() else p.cell
		b.put_u32(id)
		b.put_16(c.x)
		b.put_16(c.y)
		b.put_u8(p.facing)
		b.put_u8(p.size.x)
		b.put_u8(p.size.y)
		b.put_u8(state_flags(p))
	var npcs: Array[TActor] = []
	if replicate_npcs:
		for a: TActor in room.world.get_actors():
			if not room.owners.has(a.id) and not a.removed and not a.follower:
				npcs.append(a)
	b.put_u16(npcs.size())
	for a: TActor in npcs:
		var c: Vector2i = a.motion_to if a.is_moving() else a.cell
		b.put_u32(a.id)
		b.put_16(c.x)
		b.put_16(c.y)
		b.put_u8(a.facing)
		b.put_u8(state_flags(a))
	session.send(peer, b.data_array)


func _despawn_from_room(room: Room, peer: int) -> void:
	var actor: TActor = room.players.get(peer)
	room.players.erase(peer)
	if actor == null:
		return
	room.owners.erase(actor.id)
	room.world.remove_actor(actor.id)
	if peer != TNetSession.AUTHORITY:
		player_despawned.emit(peer, actor, room.world)


func _on_player_left(peer: int) -> void:
	if not is_authority():
		return
	_epochs.erase(peer)
	_serials.erase(peer)
	_entered.erase(peer)
	var room: Room = _peer_room.get(peer)
	_peer_room.erase(peer)
	if room == null:
		return
	_despawn_from_room(room, peer)
	_leave_buf.encode_u32(2, peer)
	_broadcast_room(room, _leave_buf, peer)
	if room.players.is_empty() and not room.local:
		_close_room(room)


func _on_session_ended(_reason: String) -> void:
	stop()


func _bump_epoch(peer: int) -> void:
	_epochs[peer] = (int(_epochs.get(peer, 0)) + 1) & 0xFF


func _process_intents() -> void:
	var n: int = _intent_queue.size()
	_intent_order.resize(n)
	for i: int in n:
		_intent_order[i] = i
	_intent_order.sort_custom(_intent_before)
	var held_peer: int = 0
	var held_count: int = 0
	for i: int in _intent_order:
		var peer: int = _intent_peers[i]
		if peer != held_peer:
			held_peer = 0
			held_count = 0
		if held_peer == 0 and _process_intent(peer, _intent_queue[i]):
			continue
		if held_peer == 0:
			held_peer = peer
		held_count += 1
		if held_count > max_held_intents:
			_reject_held(peer, _intent_queue[i])
		else:
			_held_queue.append(_intent_queue[i])
			_held_peers.append(peer)
	_intent_queue.clear()
	_intent_peers.clear()
	if not _held_queue.is_empty():
		_intent_queue.append_array(_held_queue)
		_intent_peers.append_array(_held_peers)
		_held_queue.clear()
		_held_peers.clear()


func _intent_before(a: int, b: int) -> bool:
	var pa: int = _intent_peers[a]
	var pb: int = _intent_peers[b]
	if pa != pb:
		return pa < pb
	return a < b


func _process_intent(peer: int, packet: PackedByteArray) -> bool:
	var room: Room = _peer_room.get(peer)
	if room == null:
		return true
	var actor: TActor = room.players.get(peer)
	if actor == null:
		return true
	if packet[1] == MSG_TALK:
		return _process_talk(peer, room, actor, packet)
	if packet[2] != int(_epochs.get(peer, 0)):
		return true
	if packet[1] == MSG_TURN:
		if not TDir.is_valid(packet[3]):
			return true
		if actor.is_moving() and not TMotion.is_in_place(actor.motion):
			return false
		room.world.face(actor, packet[3])
		return true
	var seq: int = packet.decode_u16(3)
	var from: Vector2i = Vector2i(packet.decode_s16(7), packet.decode_s16(9))
	var dir: int = packet[11]
	var speed: int = packet[12]
	if not player_speeds.has(speed):
		_reject(peer, actor, seq, TCollision.BLOCKED)
		return true
	var at: Vector2i = actor.motion_to if actor.is_moving() else actor.cell
	if at != from:
		_reject(peer, actor, seq, TCollision.BLOCKED)
		return true
	if actor.is_moving():
		if not TMotion.is_in_place(actor.motion):
			return false
		room.world.cancel_motion(actor)
	var r: int = room.world.check_step(actor, dir, speed)
	if r != TCollision.NONE:
		room.world.bump(actor, dir, r, TMotion.IN_PLACE_SLOW)
		_reject(peer, actor, seq, r)
		return true
	intents_accepted += 1
	room.world.force_step(actor, dir, speed)
	return true


func _reject_held(peer: int, packet: PackedByteArray) -> void:
	var room: Room = _peer_room.get(peer)
	var actor: TActor = room.players.get(peer) if room != null else null
	if actor != null and packet[1] == MSG_INTENT and packet[2] == int(_epochs.get(peer, 0)):
		_reject(peer, actor, packet.decode_u16(3), TCollision.BUSY)
	elif packet[1] == MSG_TALK and packet[3] == TALK_BEGIN:
		_send_talk_state(peer, packet.decode_u32(4), TALK_REFUSED)


func _reject(peer: int, actor: TActor, seq: int, flags: int) -> void:
	intents_rejected += 1
	_bump_epoch(peer)
	_send_reject(peer, actor, seq, flags)


func _send_reject(peer: int, actor: TActor, seq: int, flags: int) -> void:
	var c: Vector2i = actor.motion_to if actor.is_moving() else actor.cell
	_reject_buf[2] = _epochs.get(peer, 0)
	_reject_buf.encode_u16(3, seq)
	_reject_buf.encode_s16(5, c.x)
	_reject_buf.encode_s16(7, c.y)
	_reject_buf[9] = actor.facing
	_reject_buf.encode_u16(10, flags & 0xFFFF)
	_reject_buf[12] = state_flags(actor)
	session.send(peer, _reject_buf)


func _on_room_step(actor: TActor, from: Vector2i, dir: int, speed: int, room: Room) -> void:
	var owner: int = room.owners.get(actor.id, 0)
	if owner == 0 and (not replicate_npcs or actor.follower):
		return
	_step_buf[1] = MSG_STEP if owner > 0 else MSG_ACTOR_STEP
	_step_buf.encode_u32(2, owner if owner > 0 else actor.id)
	_step_buf.encode_s16(6, from.x)
	_step_buf.encode_s16(8, from.y)
	_step_buf[10] = dir
	_step_buf[11] = speed
	_step_buf[12] = state_flags(actor)
	_broadcast_room(room, _step_buf, owner)


func _on_room_turn(actor: TActor, dir: int, room: Room) -> void:
	var owner: int = room.owners.get(actor.id, 0)
	if owner == 0 and (not replicate_npcs or actor.follower):
		return
	_face_buf[2] = PLACE_PLAYER if owner > 0 else PLACE_ACTOR
	_face_buf.encode_u32(3, owner if owner > 0 else actor.id)
	_face_buf[7] = dir
	_broadcast_room(room, _face_buf, owner)


func _process_talk(peer: int, room: Room, actor: TActor, packet: PackedByteArray) -> bool:
	var talks: TTalk = room.world.get_talks()
	var id: int = packet.decode_u32(4)
	var current: TTalkSession = talks.session_for(actor)
	if packet[3] != TALK_BEGIN:
		if current != null and current.target.id == id:
			_peer_ending = peer
			talks.end(current)
			_peer_ending = 0
		return true
	if actor.is_moving() and not TMotion.is_in_place(actor.motion):
		return false
	var target: TActor = room.world.get_actor(id)
	if target == null or target.is_player or not in_talk_reach(room.world, actor, target):
		_send_talk_state(peer, id, TALK_REFUSED)
		return true
	if current != null and current.target == target:
		if current.is_active():
			_send_talk_state(peer, id, TALK_READY)
		return true
	if talks.begin(actor, target, peer) == null:
		_send_talk_state(peer, id, TALK_REFUSED)
	return true


static func in_talk_reach(world: TWorld, talker: TActor, target: TActor) -> bool:
	if world.find_interaction_target(talker) == target:
		return true
	return target.occupies(world.interaction_cell(talker)) \
		and TWorld.elevations_compatible(talker.elevation, target.elevation)


func _on_room_talk_started(talk: TTalkSession, _room: Room) -> void:
	if talk.peer > TNetSession.AUTHORITY:
		_send_talk_state(talk.peer, talk.target.id, TALK_READY)


func _on_room_talk_ended(talk: TTalkSession, room: Room) -> void:
	if talk.peer > TNetSession.AUTHORITY and talk.peer != _peer_ending and room.players.has(talk.peer):
		_send_talk_state(talk.peer, talk.target.id, TALK_REFUSED)


func _send_talk_state(peer: int, actor_id: int, state: int) -> void:
	_talk_state_buf[2] = state
	_talk_state_buf.encode_u32(3, actor_id)
	session.send(peer, _talk_state_buf)


func _send_talk(op: int, actor_id: int) -> void:
	_talk_buf[2] = _epoch
	_talk_buf[3] = op
	_talk_buf.encode_u32(4, actor_id)
	session.send_to_authority(_talk_buf)


func _on_talk_request(talk: TTalkSession, begin: bool) -> void:
	if talk.talker != _local_actor or is_authority():
		return
	if talk.target.follower:
		if begin:
			_world.get_talks().confirm.call_deferred(talk)
		return
	if begin and _waiting:
		return
	_send_talk(TALK_BEGIN if begin else TALK_END, talk.target.id)


func _on_talk_state(packet: PackedByteArray) -> void:
	if _local_actor == null:
		return
	var talks: TTalk = _world.get_talks()
	var talk: TTalkSession = talks.session_for(_local_actor)
	if talk == null or not talk.remote or talk.target.id != packet.decode_u32(3):
		return
	if packet[2] == TALK_READY:
		talks.confirm(talk)
	else:
		talks.refuse(talk)


func _clear_talk_remote() -> void:
	if _talk_world != null:
		_talk_world.get_talks().set_remote(Callable())
	_talk_world = null


func _broadcast_room(room: Room, packet: PackedByteArray, exclude: int) -> void:
	for id: int in room.players:
		if id != TNetSession.AUTHORITY and id != exclude:
			session.send(id, packet)


func _find_free(world: TWorld, cell: Vector2i, size: Vector2i, ignore: TActor, swimming: bool = false,
		elevation: int = TMapGrid.ELEVATION_TRANSITION) -> Vector2i:
	var found: Vector2i = _search_free(world, cell, size, ignore, swimming, elevation, false)
	if found == NO_CELL and world.players_pass_through:
		found = _search_free(world, cell, size, ignore, swimming, elevation, true)
	return found


func _search_free(world: TWorld, cell: Vector2i, size: Vector2i, ignore: TActor, swimming: bool,
		elevation: int, share_players: bool) -> Vector2i:
	if _cell_free(world, cell, size, ignore, swimming, elevation, share_players):
		return cell
	for r: int in range(1, spawn_search_radius + 1):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				var c: Vector2i = Vector2i(cell.x + dx, cell.y + dy)
				if _cell_free(world, c, size, ignore, swimming, elevation, share_players):
					return c
	return NO_CELL


func _cell_free(world: TWorld, cell: Vector2i, size: Vector2i, ignore: TActor, swimming: bool, elevation: int,
		share_players: bool) -> bool:
	var g: TMapGrid = world.grid
	if world.is_elevation_mismatch(elevation, cell):
		return false
	for dy: int in size.y:
		for dx: int in size.x:
			var c: Vector2i = Vector2i(cell.x + dx, cell.y - dy)
			if not g.is_inside(c) or g.is_blocked(c):
				return false
			var f: int = g.behavior_flags_at(c)
			if f & (TBehavior.F_LEDGE | TBehavior.F_COUNTER):
				return false
			if f & TBehavior.F_WATER and not swimming and g.elevation_at(c) != TMapGrid.ELEVATION_MULTI_LEVEL:
				return false
			for other: TActor in world.occupants(c):
				if other == ignore or not other.solid or (share_players and other.is_player):
					continue
				if not ghost_players or other.is_player:
					return false
			var jumper: TActor = world.jumper_landing_at(c, -1, ignore)
			if jumper != null and jumper.solid:
				return false
	return true
