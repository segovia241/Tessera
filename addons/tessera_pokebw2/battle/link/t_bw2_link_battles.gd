class_name TBw2LinkBattles
extends Node
## Battles between the players of a multiplayer session, started on the field. Talking to another
## player asks what to do with them: **Battle** sends a challenge (`TBattleNet.challenge`, a singles
## battle with the party) and waits; that player is asked "X wants to battle! Will you accept?".
## **Team up** invites them to fight together against the computer (`TBattleNet.invite_partner`, a
## multi battle: each plays its own Pokémon, one each on the field) and that player is asked "X wants
## to team up against Y!". On yes both games open the battle (`TBw2LinkBattle`), the host running it.
## The computer's side is the host's `partner_foe_name` and `partner_foe_party` (the test woods'
## Team Aqua Grunt). A player who is busy (in a
## battle, a script, a menu) declines at once; a refusal or a player gone is said with the
## challenge's reason (`BATTLE_CHALLENGE_*`).
##
## Everybody sees who is battling (a wild Pokémon, a trainer or another player): each game tells the
## host when it starts and ends a battle (`BUSY_CHANNEL`), the host passes it on to everybody (and to
## whoever joins later), and every game shows `badge_scene` (a Poké Ball rocking) over that player's
## character while it battles. Each player keeps the trainers it beat in its own save, so a trainer
## beaten by one player does not challenge that player again; the others still have it to battle.
##
## One node under the tree's root follows the session wherever the player goes: every map's
## `TesseraNetwork` is watched (`boot` connects `SceneTree.node_added`), and when its session
## starts this node makes the session's `TBattleNet` (once per session) and polls it every physics
## tick, after the network node (`process_physics_priority` -1) has polled the session.

const NODE_NAME: StringName = &"TBw2LinkBattles"
const CHOICE_BATTLE: int = 0
const CHOICE_TEAM: int = 1
const CHOICE_CANCEL: int = 2
## The channel of the battling states: a player to the host `MSG_BUSY` (u8 battling), the host to
## everybody `MSG_STATE` (u32 peer, u8 battling).
const BUSY_CHANNEL: int = TNetSession.CHANNEL_CUSTOM_START + 9
const MSG_BUSY: int = 1
const MSG_STATE: int = 2
const BADGE_NAME: StringName = &"BattleBadge"

## What shows over a player who is battling, and where (from the character's feet, pixels of the
## map: above the name tag).
var badge_scene: PackedScene = preload("res://addons/tessera_pokebw2/battle/link/battle_badge.tscn")
var badge_offset: Vector2 = Vector2(0.0, -56.0)

## The computer's trainer when two players team up (only the host's counts): a translation key or
## a name, and its team ("Species level"); a multi battle puts two of its Pokémon out at once.
var partner_foe_name: String = "WOODS_GRUNT_NAME"
var partner_foe_party: PackedStringArray = PackedStringArray(["Poochyena 9", "Shroomish 9"])

var net: TBattleNet = null
var network: TesseraNetwork = null
var _session: TNetSession = null
var _busy: bool = false
var _waiting_id: int = -1
var _waiting_peer: int = 0
var _player: TesseraPlayer = null
var _battling: Dictionary[int, bool] = {}
var _local_battling: bool = false


## Watches every `TesseraNetwork` that enters the tree, and those already in it.
static func boot() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	if tree.root != null:
		for found: Node in tree.root.find_children("*", "TesseraNetwork", true, false):
			_watch(found as TesseraNetwork)


## The node of this run (made on first use).
static func of(tree: SceneTree) -> TBw2LinkBattles:
	if tree == null or tree.root == null:
		return null
	var found: TBw2LinkBattles = tree.root.get_node_or_null(NodePath(String(NODE_NAME))) as TBw2LinkBattles
	if found == null:
		found = TBw2LinkBattles.new()
		found.name = NODE_NAME
		tree.root.add_child.call_deferred(found)
	return found


static func _on_node_added(node: Node) -> void:
	if node is TesseraNetwork:
		_watch(node as TesseraNetwork)


static func _watch(node: TesseraNetwork) -> void:
	var started: Callable = _on_session_started.bind(node)
	if not node.session_started.is_connected(started):
		node.session_started.connect(started)
	if node.is_inside_tree() and node.is_online():
		_on_session_started(node)


static func _on_session_started(node: TesseraNetwork) -> void:
	if not is_instance_valid(node):
		return
	var links: TBw2LinkBattles = of(node.get_tree())
	if links != null:
		links.attach(node)


## Follows `node`'s session: its battles, and talking to the players of its map.
func attach(node: TesseraNetwork) -> void:
	network = node
	if node.session != _session:
		_dispose()
		_session = node.session
		net = TBattleNet.new(_session)
		net.challenged.connect(_on_challenged)
		net.challenge_closed.connect(_on_challenge_closed)
		net.battle_started.connect(_on_battle_started)
		net.partner_invited.connect(_on_partner_invited)
		net.partner_ai_name = _foe_name()
		net.backend_factory = func() -> TBattleBackend: return TBw2LinkEngine.new()
		_session.register_channel(BUSY_CHANNEL, _on_busy_packet)
		_session.player_joined.connect(_on_player_joined)
		_session.player_left.connect(_on_player_left)
		_battling.clear()
		_local_battling = false
		net.partner_ai_team = foe_team()
	var map: TesseraMap = node.map if node.map != null else node.get_parent() as TesseraMap
	if map != null and not map.actor_interacted.is_connected(_on_interacted):
		map.actor_interacted.connect(_on_interacted)


func _dispose() -> void:
	if net != null:
		net.dispose()
	if _session != null:
		_session.unregister_channel(BUSY_CHANNEL)
		if _session.player_joined.is_connected(_on_player_joined):
			_session.player_joined.disconnect(_on_player_joined)
		if _session.player_left.is_connected(_on_player_left):
			_session.player_left.disconnect(_on_player_left)
	_battling.clear()
	_local_battling = false
	_refresh_badges()
	net = null
	_session = null


func _ready() -> void:
	process_physics_priority = 0


func _physics_process(_delta: float) -> void:
	if net == null:
		return
	if _session == null or not _session.is_active():
		_dispose()
		return
	net.poll()
	var battling: bool = TBw2WildBattle.is_running() or TBw2LinkBattle.is_running()
	if battling != _local_battling:
		_local_battling = battling
		_send_battling(battling)
	_refresh_badges()


## Whether the player `peer` is battling, as this game knows it.
func is_battling(peer: int) -> bool:
	return bool(_battling.get(peer, false))


func _send_battling(battling: bool) -> void:
	var me: int = _session.local_peer_id()
	if _session.is_authority():
		_set_battling(me, battling)
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(BUSY_CHANNEL)
	b.put_u8(MSG_BUSY)
	b.put_u8(1 if battling else 0)
	_session.send_to_authority(b.data_array)
	_battling[me] = battling


## The host's record of a player's state, passed on to everybody else.
func _set_battling(peer: int, battling: bool) -> void:
	_battling[peer] = battling
	if _session != null and _session.is_authority():
		_session.broadcast(_state_packet(peer, battling))


func _state_packet(peer: int, battling: bool) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(BUSY_CHANNEL)
	b.put_u8(MSG_STATE)
	b.put_u32(peer)
	b.put_u8(1 if battling else 0)
	return b.data_array


func _on_busy_packet(from: int, packet: PackedByteArray) -> void:
	if packet.size() < 3:
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.data_array = packet
	b.seek(1)
	var kind: int = b.get_u8()
	if kind == MSG_BUSY and _session.is_authority():
		_set_battling(from, b.get_u8() != 0)
	elif kind == MSG_STATE and not _session.is_authority() and packet.size() >= 7:
		var peer: int = b.get_u32()
		_battling[peer] = b.get_u8() != 0


## The host tells a player who just joined who is battling.
func _on_player_joined(peer: int, _player_name: String) -> void:
	if _session == null or not _session.is_authority():
		return
	for other: int in _battling.keys():
		if _battling[other]:
			_session.send(peer, _state_packet(other, true))


func _on_player_left(peer: int) -> void:
	_battling.erase(peer)


## Puts `badge_scene` over every other player who is battling and takes it off the others.
func _refresh_badges() -> void:
	if network == null or not is_instance_valid(network) or _session == null:
		return
	for peer: int in _session.players().keys():
		if peer == _session.local_peer_id():
			continue
		var node: TesseraActor = network.remote_node(peer)
		if node == null or not is_instance_valid(node):
			continue
		var badge: Node = node.get_node_or_null(NodePath(String(BADGE_NAME)))
		if is_battling(peer) and badge == null and badge_scene != null:
			var made: Node2D = badge_scene.instantiate() as Node2D
			made.name = BADGE_NAME
			made.position = badge_offset
			node.add_child(made)
		elif not is_battling(peer) and badge != null:
			badge.queue_free()


## The peer whose character is `node` on the current map, 0 when it is no player.
func peer_of(node: TesseraActor) -> int:
	if network == null or not is_instance_valid(network) or not network.is_online():
		return 0
	for peer: int in network.session.players().keys():
		if peer != network.local_peer_id() and network.remote_node(peer) == node:
			return peer
	return 0


## The computer's team when two players team up, as a Showdown team.
func foe_team() -> String:
	var entries: PackedStringArray = PackedStringArray()
	for entry: String in partner_foe_party:
		var level: int = entry.get_slice(" ", entry.get_slice_count(" ") - 1).to_int()
		var species: String = entry.substr(0, entry.rfind(" ")) if level > 0 else entry
		var pokemon: TPokemon = TPokemon.create(species, maxi(level, 1))
		if pokemon != null:
			entries.append(pokemon.to_packed())
	return "]".join(entries)


func _foe_name() -> String:
	return str(TranslationServer.translate(StringName(partner_foe_name)))


## The party as a Showdown team, in party order: every Pokémon, or with `most` > 0 the first
## `most` that can fight (a multi battle takes three from each player, `TBattleNet.partner_team_size`).
static func team(most: int = 0) -> String:
	var entries: PackedStringArray = PackedStringArray()
	for member: TPokemon in TParty.current().members:
		if most > 0 and (member.is_fainted() or entries.size() >= most):
			continue
		entries.append(member.to_packed())
	return "]".join(entries)


func _on_interacted(actor_node: TesseraActor, target_node: TesseraActor, _cell: Vector2i) -> void:
	var player: TesseraPlayer = actor_node as TesseraPlayer
	var peer: int = peer_of(target_node)
	if player == null or peer == 0 or net == null or _is_busy():
		return
	_challenge(player, peer)


func _challenge(player: TesseraPlayer, peer: int) -> void:
	_hold(player)
	var who: String = network.player_display_name(peer)
	var choices: PackedStringArray = PackedStringArray(["LINK_CHOICE_BATTLE", "LINK_CHOICE_TEAM", "LINK_CHOICE_CANCEL"])
	var picked: int = await TMessage.choose(get_tree(), _text(&"LINK_ASK_WHAT", who), choices, CHOICE_BATTLE, CHOICE_CANCEL)
	if picked == CHOICE_CANCEL or net == null:
		_release()
		return
	if TParty.current().first_able() < 0:
		await TMessage.show(get_tree(), _text(&"LINK_NO_POKEMON", who))
		_release()
		return
	_waiting_peer = peer
	if picked == CHOICE_TEAM:
		_waiting_id = net.invite_partner(peer, team(net.partner_team_size))
	else:
		_waiting_id = net.challenge(peer, TBattleBackend.SINGLES, team())
	TMessage.open(get_tree(), _text(&"LINK_WAITING", who))


func _on_challenged(challenger: int, challenge_id: int, _format: String) -> void:
	var player: TesseraPlayer = _local_player()
	if player == null or _is_busy() or TParty.current().first_able() < 0:
		net.decline(challenger, challenge_id)
		return
	_hold(player)
	var who: String = network.player_display_name(challenger)
	var yes: bool = await TMessage.ask(get_tree(), _text(&"LINK_CHALLENGED", who))
	if net == null:
		_release()
		return
	if yes:
		net.accept(challenger, challenge_id, team())
		TMessage.open(get_tree(), _text(&"LINK_WAITING", who))
	else:
		net.decline(challenger, challenge_id)
		_release()


func _on_partner_invited(inviter: int, invite_id: int) -> void:
	var player: TesseraPlayer = _local_player()
	if player == null or _is_busy() or TParty.current().first_able() < 0:
		net.decline_partner(inviter, invite_id)
		return
	_hold(player)
	var who: String = network.player_display_name(inviter)
	var text: String = str(TranslationServer.translate(&"LINK_PARTNER_INVITED")).format({"name": who, "foe": _foe_name()})
	var yes: bool = await TMessage.ask(get_tree(), text)
	if net == null:
		_release()
		return
	if yes:
		net.accept_partner(inviter, invite_id, team(net.partner_team_size))
		TMessage.open(get_tree(), _text(&"LINK_WAITING", who))
	else:
		net.decline_partner(inviter, invite_id)
		_release()


func _on_challenge_closed(_peer: int, challenge_id: int, reason: String) -> void:
	if challenge_id != _waiting_id and _waiting_id >= 0:
		return
	var waited: bool = _waiting_id >= 0
	_waiting_id = -1
	_waiting_peer = 0
	if not waited and not _busy:
		return
	TMessage.close()
	await TMessage.show(get_tree(), str(TranslationServer.translate(StringName(reason))))
	_release()


func _on_battle_started(battle_client: TBattleNetClient) -> void:
	_waiting_id = -1
	_waiting_peer = 0
	TMessage.close()
	var map: TesseraMap = network.map if network != null and is_instance_valid(network) else null
	var battle: TBw2LinkBattle = TBw2LinkBattle.start(map, battle_client)
	if battle == null:
		net.send_forfeit(battle_client)
		_release()
		return
	battle.finished.connect(func(_winner: String) -> void: _release(), CONNECT_ONE_SHOT)


func _is_busy() -> bool:
	if _busy or TBw2LinkBattle.is_running() or TBw2WildBattle.is_running() or TBw2Encounters.is_busy() or TMessage.is_open():
		return true
	var map: TesseraMap = network.map if network != null and is_instance_valid(network) else null
	var scripts: TesseraMapScripts = TesseraMapScripts.of(map) if map != null else null
	return scripts != null and scripts.is_running()


func _local_player() -> TesseraPlayer:
	var map: TesseraMap = network.map if network != null and is_instance_valid(network) else null
	return TBw2Encounters.local_player(map) if map != null else null


func _hold(player: TesseraPlayer) -> void:
	_busy = true
	_player = player
	if player != null and player.player_controller != null:
		player.player_controller.lock(self)


func _release() -> void:
	_busy = false
	if _player != null and is_instance_valid(_player) and _player.player_controller != null:
		_player.player_controller.unlock(self)
	_player = null


func _text(key: StringName, who: String) -> String:
	return str(TranslationServer.translate(key)).format({"name": who})
