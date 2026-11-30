class_name TBw2LinkFollow
extends RefCounted
## One player following another in a multiplayer session, asked for and answered on the field
## (`TBw2LinkBattles` offers **Follow** when talking to a player). The follower asks, the other player
## is asked "X wants to follow you. Will you let them?", and on yes the follower's character walks
## behind the leader by itself (`TFollow`: on the cell the leader left, at its speed, catching up when
## behind), through doors and over map edges (when the leader leaves the map the follower walks to
## its last cell and takes the same step, or bumps the same way as the player does into doors and
## exit mats, `TWorld.bump`). Moving with the pad, or **Stop following** when talking,
## ends it; a player leaving ends it too.
##
## While following, the follower's own character is a ghost in its own game (`TActor.ghost`): its
## characters, which stand where its own story puts them, never stop it, and it sets off no event
## by stepping (its controller is locked). In a shared world (`TesseraNetwork.separate_games` off)
## the host, whose world decides every step, also makes it not solid (`TActor.solid`). The follower
## starts no wild encounter and no trainer sees it (`is_following`): the leader's battles are the
## pair's.
##
## Messages go through the host on `CHANNEL` (`kind`, u32 other player, u8 value): ASK (the follower
## to the leader; value 1 when the follower is a girl), REPLY (the leader's answer: bit 0 yes, bit 1
## the leader is a girl), STOP (either side). Each side keeps the other's gender (`partner_girl`) for
## the pair's battles (who throws from behind). The host keeps the pairs (`pairs`:
## follower -> leader) and passes each message on to the other player with the sender's id.

signal asked(follower: int)
signal answered(leader: int, yes: bool)
signal stopped(other: int)

const CHANNEL: int = TNetSession.CHANNEL_CUSTOM_START + 10
const MSG_ASK: int = 1
const MSG_REPLY: int = 2
const MSG_STOP: int = 3
const COMPONENT: StringName = &"link_follow"
const PAD: Array[int] = [TPad.DPAD_UP, TPad.DPAD_DOWN, TPad.DPAD_LEFT, TPad.DPAD_RIGHT]

## The player this game follows (0: none) and the one following it (0: none).
var leader: int = 0
var follower: int = 0
## Host: follower -> leader of every pair of the session.
var pairs: Dictionary[int, int] = {}
## Whether the other player of the pair plays a girl (Rosa's sprites in the pair's battles).
var partner_girl: bool = false

var _session: TNetSession = null
var _network: TesseraNetwork = null
var _ghosts: Array[TActor] = []
var _last_cell: Vector2i = Vector2i(-1, -1)
var _last_facing: int = TDir.NONE
var _bumped: bool = false
var _asker_girls: Dictionary[int, bool] = {}
var _locked: TesseraPlayer = null


func _init(session: TNetSession) -> void:
	_session = session
	_session.register_channel(CHANNEL, _on_packet)
	_session.player_left.connect(_on_player_left)


func dispose() -> void:
	_end_local()
	_restore_ghosts()
	if _session != null:
		_session.unregister_channel(CHANNEL)
		if _session.player_left.is_connected(_on_player_left):
			_session.player_left.disconnect(_on_player_left)
	_session = null


func is_following() -> bool:
	return leader != 0


## Asks `peer` to let this game's player follow them.
func ask(peer: int) -> void:
	_send(MSG_ASK, peer, 1 if local_girl() else 0)


## Answers a player who asked to follow.
func reply(asker: int, yes: bool) -> void:
	_send(MSG_REPLY, asker, (1 if yes else 0) | (2 if local_girl() else 0))
	if yes:
		follower = asker
		partner_girl = _asker_girls.get(asker, false)


## Whether this game's player is a girl (the save's `player_gender`).
static func local_girl() -> bool:
	return TSave.state() != null and int(TSave.state().get_var(&"player_gender")) == 1


## Ends the pair this game is in with `peer` (following or being followed).
func stop(peer: int) -> void:
	if peer == 0:
		return
	_send(MSG_STOP, peer, 0)
	_ended_with(peer)


## Every physics tick, after the session polled: the host keeps the followers ghostly; the follower
## walks behind its leader.
func tick(network: TesseraNetwork) -> void:
	_network = network
	if _session == null or network == null or not is_instance_valid(network):
		return
	if _session.is_authority():
		_ghost_followers(network)
	if leader != 0:
		_follow(network)


func _follow(network: TesseraNetwork) -> void:
	var map: TesseraMap = network.map
	var player: TesseraPlayer = TBw2Encounters.local_player(map) if map != null else null
	if player == null or player.actor == null or map.world == null:
		return
	if _pad_pressed():
		stop(leader)
		return
	if _locked != player:
		_unlock()
		_locked = player
		if player.player_controller != null:
			player.player_controller.lock(self)
	player.actor.solid = false
	player.actor.ghost = true
	var node: TesseraActor = network.remote_node(leader)
	var follow: TFollow = player.actor.get_component(COMPONENT) as TFollow
	if node != null and is_instance_valid(node) and node.actor != null and not node.actor.removed:
		if follow == null:
			follow = TFollow.new()
			player.actor.add_component(COMPONENT, follow)
			follow.start(node.actor)
		elif follow.leader != node.actor:
			follow.start(node.actor)
		_last_cell = node.actor.motion_to if node.actor.is_moving() else node.actor.cell
		_last_facing = node.actor.facing
		_bumped = false
		return
	if follow != null:
		player.actor.remove_component(COMPONENT)
	if player.actor.is_moving() or _last_facing == TDir.NONE or TMapTravel.is_traveling():
		return
	var to_last: Vector2i = _last_cell - player.actor.cell
	if to_last != Vector2i.ZERO and absi(to_last.x) + absi(to_last.y) == 1:
		map.world.try_step(player.actor, TDir.from_vector(to_last), TMotion.WALK)
	elif to_last == Vector2i.ZERO and not _bumped:
		var flags: int = map.world.try_step(player.actor, _last_facing, TMotion.WALK)
		if flags != TCollision.NONE:
			_bumped = true
			map.world.bump(player.actor, _last_facing, flags)


func _pad_pressed() -> bool:
	for button: int in PAD:
		if Input.is_action_pressed(TPad.action(button)):
			return true
	return false


func _ghost_followers(network: TesseraNetwork) -> void:
	var wanted: Array[TActor] = []
	for peer: int in pairs.keys():
		var actor: TActor = null
		if peer == _session.local_peer_id():
			var player: TesseraPlayer = TBw2Encounters.local_player(network.map) if network.map != null else null
			actor = player.actor if player != null else null
		else:
			actor = network.sync.remote_actor(peer) if network.sync != null else null
		if actor != null:
			actor.solid = false
			wanted.append(actor)
	for actor: TActor in _ghosts:
		if not wanted.has(actor) and actor != null:
			actor.solid = true
	_ghosts = wanted


func _restore_ghosts() -> void:
	for actor: TActor in _ghosts:
		if actor != null:
			actor.solid = true
	_ghosts.clear()


func _send(kind: int, peer: int, value: int) -> void:
	if _session == null:
		return
	var me: int = _session.local_peer_id()
	if _session.is_authority():
		_host_relay(me, kind, peer, value)
		return
	_session.send_to_authority(_packet(kind, peer, value))


func _packet(kind: int, peer: int, value: int) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(CHANNEL)
	b.put_u8(kind)
	b.put_u32(peer)
	b.put_u8(value)
	return b.data_array


## The host: records the pairs and passes the message to `to` as coming from `from`.
func _host_relay(from: int, kind: int, to: int, value: int) -> void:
	if not _session.players().has(to) or to == from:
		return
	match kind:
		MSG_REPLY:
			if value & 1 != 0:
				pairs[to] = from
		MSG_STOP:
			if pairs.get(from, 0) == to:
				pairs.erase(from)
			if pairs.get(to, 0) == from:
				pairs.erase(to)
	if to == _session.local_peer_id():
		_receive(from, kind, value)
	else:
		_session.send(to, _packet(kind, from, value))


func _on_packet(from: int, packet: PackedByteArray) -> void:
	if packet.size() < 7:
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(1)
	var kind: int = b.get_u8()
	var peer: int = b.get_u32()
	var value: int = b.get_u8()
	if _session.is_authority():
		_host_relay(from, kind, peer, value)
	else:
		_receive(peer, kind, value)


func _receive(other: int, kind: int, value: int) -> void:
	match kind:
		MSG_ASK:
			_asker_girls[other] = value & 1 != 0
			asked.emit(other)
		MSG_REPLY:
			if value & 1 != 0:
				leader = other
				partner_girl = value & 2 != 0
				_last_cell = Vector2i(-1, -1)
				_last_facing = TDir.NONE
			answered.emit(other, value & 1 != 0)
		MSG_STOP:
			_ended_with(other)
			stopped.emit(other)


func _ended_with(peer: int) -> void:
	if leader == peer:
		_end_local()
	if follower == peer:
		follower = 0


func _end_local() -> void:
	leader = 0
	var player: TesseraPlayer = _locked
	if player != null and is_instance_valid(player) and player.actor != null:
		player.actor.remove_component(COMPONENT)
		player.actor.solid = true
		player.actor.ghost = false
	_unlock()


func _unlock() -> void:
	if _locked != null and is_instance_valid(_locked) and _locked.player_controller != null:
		_locked.player_controller.unlock(self)
	_locked = null


func _on_player_left(peer: int) -> void:
	pairs.erase(peer)
	for other: int in pairs.keys():
		if pairs[other] == peer:
			pairs.erase(other)
	if peer == leader or peer == follower:
		_ended_with(peer)
		stopped.emit(peer)
