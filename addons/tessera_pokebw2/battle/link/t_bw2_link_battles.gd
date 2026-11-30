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
## While one player follows another (`TBw2LinkFollow`), the leader's wild encounters and trainers
## are the pair's battles: its wild encounters come two at a time (as B2W2's paired encounters) and
## `TBw2WildBattle` asks for a team battle (`request_team`, `TBattleNet.invite_partner` with the
## encounter as the computer's side); the follower's game accepts by itself and both fight, each
## its own Pokémon. Before the invitation the leader sends the encounter (`MSG_TEAM_INFO`: the
## battle's context and the foes) so the follower's game plays the same battle screen
## (`TBw2WildBattle.start_team`: the trainer's or the wild Pokémon's entrance, both players
## throwing from behind, `team_girls`). If the follower cannot (busy, gone) the leader battles alone.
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
const CHOICE_FOLLOW: int = 2
const CHOICE_CANCEL: int = 3
## The channel of the battling states: a player to the host `MSG_BUSY` (u8 battling), the host to
## everybody `MSG_STATE` (u32 peer, u8 battling).
const BUSY_CHANNEL: int = TNetSession.CHANNEL_CUSTOM_START + 9
const MSG_BUSY: int = 1
const MSG_STATE: int = 2
## The leader to its follower, through the host: u32 the other player, then the encounter as JSON.
const MSG_TEAM_INFO: int = 3
## Whether a player plays a girl (Rosa) or a boy (Nate), for the battles between players (who shows
## in front and who throws from behind): a player to the host `MSG_LOOK` (u8 girl) when its session
## starts, the host to everybody (u32 peer, u8 girl), also to whoever joins later.
const MSG_LOOK: int = 4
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
## Following another player (`TBw2LinkFollow`), made with the session.
var follow: TBw2LinkFollow = null
var network: TesseraNetwork = null
var _session: TNetSession = null
var _busy: bool = false
var _waiting_id: int = -1
var _waiting_peer: int = 0
var _player: TesseraPlayer = null
var _battling: Dictionary[int, bool] = {}
var _local_battling: bool = false
var _girls: Dictionary[int, bool] = {}
var _follow_waiting: bool = false
var _team_id: int = -1
var _team_client: TBattleNetClient = null
var _team_done: bool = false
var _team_info: Dictionary = {}
var _team_info_from: int = 0
## How long the leader waits for the follower's game to join a team battle (ticks).
var team_wait_ticks: int = 600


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
		follow = TBw2LinkFollow.new(_session)
		follow.asked.connect(_on_follow_asked)
		follow.answered.connect(_on_follow_answered)
		follow.stopped.connect(_on_follow_stopped)
		_session.player_joined.connect(_on_player_joined)
		_session.player_left.connect(_on_player_left)
		_battling.clear()
		_local_battling = false
		_girls.clear()
		net.partner_ai_team = foe_team()
		_send_look()
	var map: TesseraMap = node.map if node.map != null else node.get_parent() as TesseraMap
	if map != null and not map.actor_interacted.is_connected(_on_interacted):
		map.actor_interacted.connect(_on_interacted)


func _dispose() -> void:
	if net != null:
		net.dispose()
	if follow != null:
		follow.dispose()
	follow = null
	if _session != null:
		_session.unregister_channel(BUSY_CHANNEL)
		if _session.player_joined.is_connected(_on_player_joined):
			_session.player_joined.disconnect(_on_player_joined)
		if _session.player_left.is_connected(_on_player_left):
			_session.player_left.disconnect(_on_player_left)
	_battling.clear()
	_local_battling = false
	_girls.clear()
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
	if follow != null:
		follow.tick(network)
	var battling: bool = TBw2WildBattle.is_running() or TBw2LinkBattle.is_running()
	if battling != _local_battling:
		_local_battling = battling
		_send_battling(battling)
	_refresh_badges()


## Whether this game's player leads another one on its map (`TBw2LinkFollow`): its encounters are
## the pair's.
func is_leading() -> bool:
	if follow == null or follow.follower == 0 or net == null or network == null or not is_instance_valid(network):
		return false
	return network.is_online() and network.remote_node(follow.follower) != null


## Whether the local player leads another (for systems without the node at hand).
static func leads() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var found: TBw2LinkBattles = tree.root.get_node_or_null(NodePath(String(NODE_NAME))) as TBw2LinkBattles if tree != null and tree.root != null else null
	return found != null and found.is_leading()


## Asks the follower to fight `foes` together (`foe_name`: the trainer's, or the wild ones'); the
## network client of the team battle, or null when the follower's game did not join in time.
func request_team(foes: Array[TPokemon], foe_name: String, context: Dictionary = {}) -> TBattleNetClient:
	if not is_leading():
		return null
	_send_team_info(follow.follower, team_info(foes, context))
	var entries: PackedStringArray = PackedStringArray()
	for foe: TPokemon in foes:
		entries.append(foe.to_packed())
	_team_client = null
	_team_done = false
	_team_id = net.invite_partner(follow.follower, team(net.partner_team_size), "]".join(entries), foe_name)
	if _team_id < 0:
		return null
	for i: int in team_wait_ticks:
		if _team_done:
			break
		await get_tree().physics_frame
	if not _team_done:
		net.cancel_partner(_team_id)
		_team_id = -1
	return _team_client


## The pair's two players from left to right (the leader, then its follower): whether each plays a
## girl, for their back sprites in the pair's battles.
func team_girls() -> Array[bool]:
	var mine: bool = TBw2LinkFollow.local_girl()
	var other: bool = follow.partner_girl if follow != null else false
	if follow != null and follow.leader != 0:
		return [other, mine]
	return [mine, other]


## The follower's side of a team battle: the same battle screen as the leader's, from the
## encounter the leader sent.
func _start_follower_battle(battle_client: TBattleNetClient) -> bool:
	var map: TesseraMap = network.map if network != null and is_instance_valid(network) else null
	var player: TesseraPlayer = TBw2Encounters.local_player(map) if map != null else null
	var foes: Array[TPokemon] = []
	for entry: Variant in _team_info.get("foes", []):
		var pair: Array = entry as Array if entry is Array else []
		if pair.size() == 2:
			var made: TPokemon = TPokemon.create(str(pair[0]), int(pair[1]))
			if made != null:
				foes.append(made)
	var context: Dictionary = (_team_info.get("context", {}) as Dictionary).duplicate() if _team_info.get("context") is Dictionary else {}
	_team_info = {}
	_team_info_from = 0
	if player == null or foes.is_empty():
		return false
	var trainer_class: String = str(context.get("trainer_class", ""))
	if not trainer_class.is_empty():
		if TBw2TrainerClasses.battle_music(trainer_class) != null:
			context["music"] = TBw2TrainerClasses.battle_music(trainer_class)
		if TBw2TrainerClasses.victory_music(trainer_class) != null:
			context["victory_music"] = TBw2TrainerClasses.victory_music(trainer_class)
	return TBw2WildBattle.start_team(map, player, foes, context, battle_client) != null


## The encounter for the follower: the battle's context (its plain values) and the foes.
static func team_info(foes: Array[TPokemon], context: Dictionary) -> Dictionary:
	var plain: Dictionary = {}
	for key: Variant in context.keys():
		var value: Variant = context[key]
		if value is bool or value is int or value is float or value is String or value is StringName:
			plain[str(key)] = value if not value is StringName else str(value)
	var list: Array = []
	for foe: TPokemon in foes:
		list.append([foe.species, foe.level])
	return {"context": plain, "foes": list}


func _send_team_info(peer: int, info: Dictionary) -> void:
	var text: String = JSON.stringify(info)
	if _session.is_authority():
		_session.send(peer, _team_info_packet(_session.local_peer_id(), text))
		return
	_session.send_to_authority(_team_info_packet(peer, text))


func _team_info_packet(peer: int, text: String) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(BUSY_CHANNEL)
	b.put_u8(MSG_TEAM_INFO)
	b.put_u32(peer)
	b.put_data(text.to_utf8_buffer())
	return b.data_array


## Whether the player `peer` plays a girl (Rosa's sprites in battles between players), as this game
## knows it; this game's own player from the save.
func is_girl(peer: int) -> bool:
	if _session != null and peer == _session.local_peer_id():
		return TBw2LinkFollow.local_girl()
	return bool(_girls.get(peer, false))


func _send_look() -> void:
	var girl: bool = TBw2LinkFollow.local_girl()
	var me: int = _session.local_peer_id()
	_girls[me] = girl
	if _session.is_authority():
		_session.broadcast(_look_packet(me, girl))
		return
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(BUSY_CHANNEL)
	b.put_u8(MSG_LOOK)
	b.put_u8(1 if girl else 0)
	_session.send_to_authority(b.data_array)


func _look_packet(peer: int, girl: bool) -> PackedByteArray:
	var b: StreamPeerBuffer = StreamPeerBuffer.new()
	b.put_u8(BUSY_CHANNEL)
	b.put_u8(MSG_LOOK)
	b.put_u32(peer)
	b.put_u8(1 if girl else 0)
	return b.data_array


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
	if kind == MSG_TEAM_INFO and packet.size() >= 6:
		var target: int = b.get_u32()
		var text: String = b.get_data(b.get_available_bytes())[1].get_string_from_utf8()
		if _session.is_authority() and target != _session.local_peer_id():
			if _session.players().has(target):
				_session.send(target, _team_info_packet(from, text))
			return
		var parsed: Variant = JSON.parse_string(text)
		_team_info = parsed as Dictionary if parsed is Dictionary else {}
		_team_info_from = target if not _session.is_authority() else from
		return
	if kind == MSG_LOOK:
		if _session.is_authority():
			_girls[from] = b.get_u8() != 0
			_session.broadcast(_look_packet(from, _girls[from]))
		elif packet.size() >= 7:
			var who: int = b.get_u32()
			_girls[who] = b.get_u8() != 0
		return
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
	for other: int in _girls.keys():
		if other != peer:
			_session.send(peer, _look_packet(other, _girls[other]))


func _on_player_left(peer: int) -> void:
	_battling.erase(peer)
	_girls.erase(peer)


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
	var paired: bool = follow != null and (follow.leader == peer or follow.follower == peer)
	var choices: PackedStringArray = PackedStringArray(["LINK_CHOICE_BATTLE", "LINK_CHOICE_TEAM",
		"LINK_CHOICE_UNFOLLOW" if paired else "LINK_CHOICE_FOLLOW", "LINK_CHOICE_CANCEL"])
	var picked: int = await TMessage.choose(get_tree(), _text(&"LINK_ASK_WHAT", who), choices, CHOICE_BATTLE, CHOICE_CANCEL)
	if picked == CHOICE_CANCEL or net == null:
		_release()
		return
	if picked == CHOICE_FOLLOW:
		if paired:
			follow.stop(peer)
			_release()
			return
		_waiting_peer = peer
		_follow_waiting = true
		follow.ask(peer)
		TMessage.open(get_tree(), _text(&"LINK_WAITING", who))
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


func _on_follow_asked(asker: int) -> void:
	var player: TesseraPlayer = _local_player()
	if player == null or _is_busy() or follow == null:
		if follow != null:
			follow.reply(asker, false)
		return
	_hold(player)
	var yes: bool = await TMessage.ask(get_tree(), _text(&"LINK_FOLLOW_ASKED", network.player_display_name(asker)))
	if follow != null:
		follow.reply(asker, yes)
	_release()


func _on_follow_answered(leader: int, yes: bool) -> void:
	if not _follow_waiting:
		return
	_follow_waiting = false
	_waiting_peer = 0
	TMessage.close()
	if not yes:
		await TMessage.show(get_tree(), _text(&"LINK_FOLLOW_REFUSED", network.player_display_name(leader)))
	_release()


func _on_follow_stopped(other: int) -> void:
	if network == null or not is_instance_valid(network) or _is_busy():
		return
	TMessage.show(get_tree(), _text(&"LINK_FOLLOW_STOPPED", network.player_display_name(other)))


func _on_partner_invited(inviter: int, invite_id: int) -> void:
	if follow != null and follow.leader == inviter:
		if TBw2WildBattle.is_running() or TBw2LinkBattle.is_running() or TParty.current().first_able() < 0:
			net.decline_partner(inviter, invite_id)
		else:
			net.accept_partner(inviter, invite_id, team(net.partner_team_size))
		return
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
	if challenge_id == _team_id:
		_team_done = true
		_team_id = -1
		return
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
	if _team_id >= 0 and battle_client.partner_peer != 0:
		_team_client = battle_client
		_team_done = true
		_team_id = -1
		return
	if follow != null and battle_client.partner_peer != 0 and battle_client.partner_peer == follow.leader \
			and _team_info_from == follow.leader and _start_follower_battle(battle_client):
		return
	_waiting_id = -1
	_waiting_peer = 0
	TMessage.close()
	var map: TesseraMap = network.map if network != null and is_instance_valid(network) else null
	var foe: int = battle_client.opponent_peer
	var battle: TBw2LinkBattle = TBw2LinkBattle.start(map, battle_client, _session.player_name_of(foe), is_girl(foe))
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
