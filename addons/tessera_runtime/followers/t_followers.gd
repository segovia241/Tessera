class_name TFollowers
extends Node
## The characters that walk behind the player on a map, in one line: player, then the companion
## (an NPC, as Cheren or Hugh on Black 2 / White 2's routes, `pair_sys.c`), then the followers that
## modules add through sources (`register_source`; the Pokémon module adds the party's Pokémon).
## Each one walks behind the one before it (`TFollow`) and is updated right after it, so the line
## steps on the same tick. Followers do not block the player nor each other.
##
## A map gets one when the player enters it (`TMapTravel.events().map_entered`): `of(map)`, or
## `current()` for the map being played. `refresh()` builds the line again, keeping the followers
## that stay where they are. `place_all()` puts the line behind the player again (after a teleport
## or a cutscene). While the player swims the followers hide; when the player lands they come out
## beside it. Maps whose properties turn `allow_followers` off show none.
##
## The companion: `pair_set(node, persistent, trainer)` (ActorPairSet), `pair_end(facing)`
## (ActorPairEnd), `pair_set_move_enable(on)` (ActorPairSetMoveEnable) and `pair_trainer()`
## (ActorPairGetTrID). It is saved (`TFollowersSection`). On another map a persistent companion
## comes back behind the player (TryRespawnFollowActor) as a copy with the same sheet and script;
## one that is not persistent ends when the player leaves by a warp (ShutdownFollowWork). Walking
## into a connected map takes the whole line along, as it stands.

signal changed

const META: StringName = &"tessera_followers"
const NODE_NAME: StringName = &"TesseraFollowers"
const NPC_KEY: StringName = &"tessera.npc"
const EVENT_NAME: StringName = &"Event"
const FLAG_IDLE: int = 1
const FLAG_STRIP: int = 2
const STRIP_FRAMES: int = 6
const MAX_LOOKS: int = 8


class Spec:
	extends RefCounted
	## What tells this follower apart between refreshes (the same key and sheet keep the node).
	var key: Variant = null
	## A res:// image every copy of the game has: a character sheet, or a strip with FLAG_STRIP.
	## Other players see the follower through it (`looks`).
	var sheet_path: String = ""
	## FLAG_IDLE (steps in place while standing), FLAG_STRIP (six frames in a row).
	var flags: int = 0
	## Set from `sheet_path` and `flags` when left empty.
	var sheet: Texture2D = null
	## What the follower says when the player talks to it (a text or a translation key).
	var message: String = ""
	## A script label run when the player talks to it instead of `message` ("res://file.pks:Label").
	var script_label: String = ""
	var node_name: String = "Follower"
	var idle_animation: bool = false


static var _sources: Dictionary[StringName, Callable] = {}
static var _current: TFollowers = null
static var _carried: Array[Dictionary] = []
static var _sheets: Dictionary[String, Texture2D] = {}

var map: TesseraMap = null
var head: TesseraActor = null
## Taken in by `withdraw` (hidden, not following) until `come_out`.
var withdrawn: bool = false
var remote_peer: int = 0
var remote_looks: Array[Dictionary] = []
var npc: TesseraActor = null
var extras: Array[TesseraActor] = []

var _keys: Dictionary[TesseraActor, Variant] = {}
var _controllers: Dictionary[TesseraActor, TController] = {}
var _made: Dictionary[TesseraActor, bool] = {}
var _fresh: Dictionary[TesseraActor, bool] = {}
var _keep: Dictionary[TesseraActor, bool] = {}
var _surfing: bool = false
var _looks: Dictionary[TesseraActor, Dictionary] = {}


## Adds a source of followers: `source(map: TesseraMap) -> Array` of `TFollowers.Spec`, in the
## order they walk after the companion. Use a named static function.
static func register_source(id: StringName, source: Callable) -> void:
	_sources[id] = source


static func unregister_source(id: StringName) -> void:
	_sources.erase(id)


static func source_ids() -> Array[StringName]:
	return _sources.keys()


## The followers of the map being played, or null.
static func current() -> TFollowers:
	if _current != null and is_instance_valid(_current) and _current.is_inside_tree():
		return _current
	return null


static func of(target: TesseraMap) -> TFollowers:
	if target == null or not target.has_meta(META):
		return null
	var known: Object = target.get_meta(META)
	if known != null and is_instance_valid(known) and known is TFollowers:
		return known as TFollowers
	return null


## Builds the followers of the map being played again (after the party or an option changed).
static func refresh_current() -> void:
	var followers: TFollowers = current()
	if followers != null:
		followers.refresh()


## The followers of `target`, made for it the first time. Null for a map without a local head.
static func attach(target: TesseraMap, entry: int = -1) -> TFollowers:
	if target == null or not target.is_inside_tree() or target.world == null:
		return null
	var existing: TFollowers = of(target)
	if existing != null:
		existing.refresh(entry)
		return existing
	var local: TesseraPlayer = _local_player(target)
	if local == null or local.actor == null:
		_carried = []
		return null
	var made: TFollowers = TFollowers.new()
	made.name = NODE_NAME
	made.map = target
	made.head = local
	target.set_meta(META, made)
	target.add_child(made, false, Node.INTERNAL_MODE_BACK)
	_current = made
	made.refresh(entry)
	return made


## The line behind another player of a network session: `looks` (`Array` of {path, flags}) are
## the followers that player has. They are rebuilt with `set_looks` and freed with `dispose`.
static func attach_remote(target: TesseraMap, remote_head: TesseraActor, peer: int, p_looks: Array[Dictionary]) -> TFollowers:
	if target == null or remote_head == null or target.world == null:
		return null
	var made: TFollowers = TFollowers.new()
	made.name = "%s%d" % [NODE_NAME, peer]
	made.map = target
	made.head = remote_head
	made.remote_peer = peer
	made.remote_looks = p_looks.duplicate(true)
	target.add_child(made, false, Node.INTERNAL_MODE_BACK)
	made.refresh()
	return made


## What other players are shown of the local line: {path, flags} per follower.
static func local_looks() -> Array[Dictionary]:
	var followers: TFollowers = current()
	return followers.looks() if followers != null else []


## The sheet of a look. A strip (FLAG_STRIP: down, down, up, up, left, left, square frames) becomes
## a character sheet (the right row is the left one mirrored); the result is kept.
static func load_sheet(path: String, flags: int = 0) -> Texture2D:
	var key: String = "%s|%d" % [path, flags & FLAG_STRIP]
	if _sheets.has(key):
		return _sheets[key]
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var texture: Texture2D = load(path) as Texture2D
	if texture != null and flags & FLAG_STRIP:
		texture = strip_to_sheet(texture)
	if texture != null:
		_sheets[key] = texture
	return texture


static func strip_to_sheet(strip: Texture2D) -> Texture2D:
	var image: Image = strip.get_image()
	if image == null:
		return null
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	var size: int = image.get_height()
	if size <= 0 or image.get_width() < size * STRIP_FRAMES:
		return strip
	var sheet: Image = Image.create(size * TesseraActor.SHEET_COLUMNS, size * TesseraActor.WALK_ROWS, false, Image.FORMAT_RGBA8)
	for row: int in 3:
		for column: int in TesseraActor.SHEET_COLUMNS:
			var frame: int = row * 2 + (0 if column == 0 else 1)
			sheet.blit_rect(image, Rect2i(frame * size, 0, size, size), Vector2i(column * size, row * size))
	for column: int in TesseraActor.SHEET_COLUMNS:
		var left: Image = image.get_region(Rect2i((4 + (0 if column == 0 else 1)) * size, 0, size, size))
		left.flip_x()
		sheet.blit_rect(left, Rect2i(0, 0, size, size), Vector2i(column * size, 3 * size))
	return ImageTexture.create_from_image(sheet)


static func on_map_entered(target: TesseraMap, entry: int) -> void:
	attach(target, entry)


## Whether a companion follows the player (the flag B2W2 keeps while one does).
static func is_paired() -> bool:
	return not TFollowersSection.shared().npc.is_empty()


## ActorPairGetTrID: the trainer who battles alongside the player, "" without a companion.
static func pair_trainer() -> String:
	return String(TFollowersSection.shared().npc.get("trainer", ""))


static func _local_player(target: TesseraMap) -> TesseraPlayer:
	for p: TesseraPlayer in target.get_players():
		if p.player_controller != null:
			return p
	return null


static func _same_key(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


func _exit_tree() -> void:
	if TMapTravel.switching and remote_peer == 0:
		_carried = _snapshot()
	if _current == self:
		_current = null
	if map != null and is_instance_valid(map) and map.has_meta(META) and map.get_meta(META) == self:
		map.remove_meta(META)


## What other players see of this line: {path, flags} per follower, in order.
func looks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for node: TesseraActor in chain():
		if out.size() >= MAX_LOOKS:
			break
		if _looks.has(node):
			out.append(_looks[node].duplicate())
		elif node.sheet != null and not node.sheet.resource_path.is_empty():
			out.append({"path": node.sheet.resource_path, "flags": FLAG_IDLE if node.idle_animation else 0})
	return out


## A remote line takes the followers its player has now.
func set_looks(looks_now: Array[Dictionary]) -> void:
	if looks_now == remote_looks:
		return
	remote_looks = looks_now.duplicate(true)
	refresh()


## Takes the line off the map and frees it.
func dispose() -> void:
	for node: TesseraActor in chain():
		if node == npc:
			_release(node)
		else:
			_drop(node)
	npc = null
	extras.clear()
	queue_free()


## The whole line after the player, in order.
func chain() -> Array[TesseraActor]:
	var out: Array[TesseraActor] = []
	if npc != null and is_instance_valid(npc):
		out.append(npc)
	for node: TesseraActor in extras:
		if is_instance_valid(node):
			out.append(node)
	return out


func follow_of(node: TesseraActor) -> TFollow:
	if node == null or node.actor == null:
		return null
	return node.actor.get_component(TFollow.NAME) as TFollow


func is_follower(node: TesseraActor) -> bool:
	return chain().has(node)


## Builds the line again: the saved companion and what the sources give. Followers that stay keep
## their place; new ones come out at the end of the line.
func refresh(entry: int = -1) -> void:
	if map == null or head == null or head.actor == null or map.world == null:
		return
	var carried: Array[Dictionary] = []
	if remote_peer == 0:
		if entry == TMapTravel.Entry.CONNECTION:
			carried = _carried
		_carried = []
	var allowed: bool = map.get_properties().allow_followers
	if remote_peer == 0:
		_restore_npc(entry, allowed, carried)
	var given: Array = []
	if remote_peer != 0:
		given = _remote_specs()
	elif allowed:
		for id: StringName in _sources:
			var listed: Variant = _sources[id].call(map)
			if listed is Array:
				given.append_array(listed as Array)
	var wanted: Array[Spec] = []
	for item: Variant in given:
		var spec: Spec = item as Spec
		if spec == null:
			continue
		if spec.sheet == null:
			spec.sheet = load_sheet(spec.sheet_path, spec.flags)
		if spec.sheet != null:
			wanted.append(spec)
	var old: Array[TesseraActor] = extras.duplicate()
	extras.clear()
	for spec: Spec in wanted:
		var reuse: TesseraActor = null
		for node: TesseraActor in old:
			if is_instance_valid(node) and _same_key(_keys.get(node), spec.key) and node.sheet == spec.sheet:
				reuse = node
				break
		if reuse != null:
			old.erase(reuse)
			_set_message(reuse, spec.message, spec.script_label)
			extras.append(reuse)
		else:
			reuse = _make(spec)
			extras.append(reuse)
		if not spec.sheet_path.is_empty():
			_looks[reuse] = {"path": spec.sheet_path, "flags": spec.flags}
		else:
			_looks.erase(reuse)
	for node: TesseraActor in old:
		_drop(node)
	_relink()
	if not carried.is_empty():
		_apply_carried(carried)
	_sync_visibility()
	changed.emit()


## Puts the whole line behind the player again.
## Takes the line in, as when the player hands the party over at a Pokémon Center: every follower
## is hidden on its leader's cell and stops following, until `come_out`. A refresh meanwhile (the
## party healed) keeps them in.
func withdraw() -> void:
	withdrawn = true
	for node: TesseraActor in chain():
		var follow: TFollow = follow_of(node)
		if follow == null:
			continue
		follow.suspended = true
		follow.hidden = true
		map.world.place_actor(node.actor, head.actor.cell, head.actor.facing)
	_sync_visibility()


## Brings a withdrawn line out again behind the player (with the followers it has now).
func come_out() -> void:
	if not withdrawn:
		return
	withdrawn = false
	for node: TesseraActor in chain():
		var follow: TFollow = follow_of(node)
		if follow != null:
			follow.suspended = _surfing
	if not _surfing:
		place_all()


func place_all() -> void:
	for node: TesseraActor in chain():
		place_behind(node)
	_sync_visibility()


## Puts a follower next to its leader (TryRespawnFollowActor): behind it when that cell can be
## stood on, else at a side or in front; with no room, on the leader's cell and hidden until the
## leader moves.
func place_behind(node: TesseraActor) -> void:
	var follow: TFollow = follow_of(node)
	if follow == null or follow.leader == null:
		return
	var leader: TActor = follow.leader
	var back: int = TDir.opposite(leader.facing)
	var vertical: bool = back == TDir.UP or back == TDir.DOWN
	var order: Array[int] = [back, TDir.LEFT if vertical else TDir.UP, TDir.RIGHT if vertical else TDir.DOWN, leader.facing]
	var tile: Vector2i = leader.cell
	var found: bool = false
	for d: int in order:
		var t: Vector2i = leader.cell + TDir.vector(d)
		if _can_stand(t, leader, node.actor):
			tile = t
			found = true
			break
	var facing: int = leader.facing
	if found and tile - leader.cell != TDir.vector(back):
		facing = TDir.toward(tile, leader.cell)
	map.world.place_actor(node.actor, tile, facing)
	follow.reset()
	follow.hidden = not found
	node.sync_view()


## ActorPairSet: `node` starts to follow the player from where it stands. `persistent`: it stays
## after a warp to another map. `trainer`: who battles alongside the player (`pair_trainer`).
## False when a companion already follows.
func pair_set(node: TesseraActor, persistent: bool = true, trainer: String = "") -> bool:
	if npc != null or node == null or node is TesseraPlayer or node.actor == null or extras.has(node):
		return false
	var sheet_path: String = node.sheet.resource_path if node.sheet != null else ""
	var event: TesseraEvent = _event_of(node)
	TFollowersSection.shared().npc = {"persistent": persistent and not sheet_path.is_empty(), "sheet": sheet_path,
		"name": String(node.name), "script": _absolute_script(event), "message": event.message if event != null else "",
		"local_id": event.local_id if event != null else 0, "trainer": trainer, "scene": map.scene_path(),
		"node": String(map.get_path_to(node))}
	npc = node
	_keep[node] = true
	_relink()
	_sync_visibility()
	changed.emit()
	return true


## ActorPairEnd: the companion stops following and stays where it is, facing `facing` when it is
## a direction (and then standing still), else moving as it did before it followed.
func pair_end(facing: int = TDir.NONE) -> void:
	if npc != null:
		var node: TesseraActor = npc
		npc = null
		_release(node)
		_made.erase(node)
		node.visible = true
		var a: TActor = node.actor
		if a != null:
			if TDir.is_valid(facing):
				a.controller = null
				map.world.face(a, facing)
			a.home_cell = a.cell
	TFollowersSection.shared().npc = {}
	_relink()
	_sync_visibility()
	changed.emit()


## ActorPairSetMoveEnable: with false the companion stands still (cutscenes) until turned back on.
func pair_set_move_enable(enabled: bool) -> void:
	var follow: TFollow = follow_of(npc)
	if follow != null:
		follow.enabled = enabled


func has_pair() -> bool:
	return npc != null


func _physics_process(_delta: float) -> void:
	update()


## Hides the line while its head surfs and brings it out beside the head when it lands; shows or
## hides each follower. Runs every physics frame.
func update() -> void:
	if head == null or not is_instance_valid(head) or head.actor == null or map == null:
		return
	var surfing: bool = head.is_surfing() or head.actor.swimming
	if surfing != _surfing:
		_surfing = surfing
		for node: TesseraActor in chain():
			var follow: TFollow = follow_of(node)
			if follow == null:
				continue
			follow.suspended = surfing
			follow.hidden = true
			if surfing:
				map.world.place_actor(node.actor, head.actor.cell, head.actor.facing)
		if not surfing and not withdrawn:
			place_all()
	_sync_visibility()


## Shows each follower unless it is hidden or stands still on its leader's cell (stacked there, as
## after crossing into a map, it would be drawn over the one it follows).
func _sync_visibility() -> void:
	for node: TesseraActor in chain():
		var follow: TFollow = follow_of(node)
		if follow != null:
			var stacked: bool = follow.leader != null and node.actor != null and node.actor.cell == follow.leader.cell and not node.actor.is_moving()
			node.visible = not follow.hidden and not stacked


func _relink() -> void:
	var leader: TesseraActor = head
	var cascade: bool = false
	for node: TesseraActor in chain():
		if node.actor == null:
			continue
		_enlist(node)
		var follow: TFollow = follow_of(node)
		var place: bool = cascade or _fresh.has(node) or (follow.leader != leader.actor and not _keep.has(node))
		cascade = place
		if follow.leader != leader.actor:
			follow.start(leader.actor)
		map.world.order_after(node.actor, leader.actor)
		_fresh.erase(node)
		_keep.erase(node)
		if place:
			place_behind(node)
		if _surfing or withdrawn:
			follow.suspended = true
			follow.hidden = true
			map.world.place_actor(node.actor, head.actor.cell, head.actor.facing)
		leader = node


func _enlist(node: TesseraActor) -> void:
	var a: TActor = node.actor
	if a == null:
		return
	if not _controllers.has(node):
		_controllers[node] = a.controller
	a.controller = null
	a.follower = true
	if a.get_component(TFollow.NAME) == null:
		a.add_component(TFollow.NAME, TFollow.new())


func _release(node: TesseraActor) -> void:
	var a: TActor = node.actor
	if a != null:
		a.remove_component(TFollow.NAME)
		a.follower = false
		if _controllers.has(node):
			a.controller = _controllers[node]
	_controllers.erase(node)
	_fresh.erase(node)
	_keep.erase(node)


func _make(spec: Spec) -> TesseraActor:
	var node: TesseraActor = TesseraActor.new()
	node.name = spec.node_name
	node.sheet = spec.sheet
	node.idle_animation = spec.idle_animation or (spec.flags & FLAG_IDLE) != 0
	var event: TesseraEvent = TesseraEvent.new()
	event.name = EVENT_NAME
	event.message = spec.message
	event.script_label = spec.script_label
	node.add_child(event)
	_add_to_map(node)
	_keys[node] = spec.key
	return node


func _add_to_map(node: TesseraActor) -> void:
	var parent: Node = head.get_parent()
	parent.add_child(node, true)
	node.global_position = map.to_global(node.position_for_pixel(head.actor.cell * map.get_tile_size()))
	map.register_actor_node(node)
	_made[node] = true
	_fresh[node] = true
	_enlist(node)


func _drop(node: TesseraActor) -> void:
	if not is_instance_valid(node):
		return
	_release(node)
	_keys.erase(node)
	_looks.erase(node)
	if _made.has(node):
		_made.erase(node)
		map.unregister_actor_node(node)
		node.queue_free()


func _set_message(node: TesseraActor, message: String, script_label: String = "") -> void:
	var event: TesseraEvent = _event_of(node)
	if event != null:
		event.message = message
		event.script_label = script_label


## What a follower stands for (its spec's `key`: for the party's, the TPokemon), or null.
func key_of(node: TesseraActor) -> Variant:
	return _keys.get(node)


func _event_of(node: TesseraActor) -> TesseraEvent:
	for child: Node in node.get_children():
		if child is TesseraEvent:
			return child as TesseraEvent
	return null


func _absolute_script(event: TesseraEvent) -> String:
	if event == null or event.script_label.is_empty():
		return ""
	if event.script_label.begins_with("res://"):
		return event.script_label
	var scripts: TesseraMapScripts = TesseraMapScripts.of(map)
	if scripts == null or scripts.script_file.is_empty():
		return event.script_label
	return scripts.script_file + ":" + event.script_label


func _can_stand(t: Vector2i, leader: TActor, self_actor: TActor) -> bool:
	var g: TMapGrid = map.grid
	if not g.is_inside(t) or g.is_blocked(t) or g.is_water(t):
		return false
	if g.behavior_flags_at(t) & (TBehavior.F_LEDGE | TBehavior.F_COUNTER):
		return false
	var le: int = g.elevation_at(leader.cell)
	var e: int = g.elevation_at(t)
	if e != le and e != TMapGrid.ELEVATION_TRANSITION and le != TMapGrid.ELEVATION_TRANSITION \
			and e != TMapGrid.ELEVATION_MULTI_LEVEL and le != TMapGrid.ELEVATION_MULTI_LEVEL:
		return false
	return map.world.actor_at(t, -1, self_actor) == null


func _restore_npc(entry: int, allowed: bool, carried: Array[Dictionary]) -> void:
	var section: TFollowersSection = TFollowersSection.shared()
	var data: Dictionary = section.npc
	if npc != null or data.is_empty():
		return
	if String(data.get("scene", "")) == map.scene_path():
		var origin: TesseraActor = map.get_node_or_null(NodePath(String(data.get("node", "")))) as TesseraActor
		if origin != null and origin.actor != null and origin.map == map:
			if allowed:
				npc = origin
				_fresh[origin] = true
			return
	var was_carried: bool = false
	for c: Dictionary in carried:
		if _same_key(c.get("key"), NPC_KEY):
			was_carried = true
	var persistent: bool = bool(data.get("persistent", false))
	if not persistent and not (was_carried and allowed and entry == TMapTravel.Entry.CONNECTION):
		section.npc = {}
		return
	if not allowed:
		return
	var sheet_path: String = String(data.get("sheet", ""))
	var sheet: Texture2D = load(sheet_path) as Texture2D if not sheet_path.is_empty() and ResourceLoader.exists(sheet_path) else null
	if sheet == null:
		section.npc = {}
		return
	var node: TesseraActor = TesseraActor.new()
	node.name = String(data.get("name", "Companion"))
	node.sheet = sheet
	var event: TesseraEvent = TesseraEvent.new()
	event.name = EVENT_NAME
	event.script_label = String(data.get("script", ""))
	event.message = String(data.get("message", ""))
	event.local_id = int(data.get("local_id", 0))
	node.add_child(event)
	_add_to_map(node)
	npc = node


func _remote_specs() -> Array[Spec]:
	var out: Array[Spec] = []
	for i: int in mini(remote_looks.size(), MAX_LOOKS):
		var look: Dictionary = remote_looks[i]
		var spec: Spec = Spec.new()
		spec.sheet_path = TNetSession.sanitize_appearance(String(look.get("path", "")))
		spec.flags = int(look.get("flags", 0))
		spec.key = "%d|%s|%d" % [i, spec.sheet_path, spec.flags]
		spec.node_name = "RemoteFollower"
		out.append(spec)
	return out


func _key_of(node: TesseraActor) -> Variant:
	return NPC_KEY if node == npc else _keys.get(node)


func _snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if head == null or not is_instance_valid(head) or head.actor == null:
		return out
	var base: Vector2i = head.actor.cell
	for node: TesseraActor in chain():
		var follow: TFollow = follow_of(node)
		if follow == null:
			continue
		var queue: Array[Vector3i] = []
		for e: Vector3i in follow.pending():
			queue.append(Vector3i(e.x - base.x, e.y - base.y, e.z))
		out.append({"key": _key_of(node), "offset": node.actor.cell - base, "last": follow.last_cell() - base,
			"facing": node.actor.facing, "hidden": follow.hidden, "queue": queue})
	return out


func _apply_carried(carried: Array[Dictionary]) -> void:
	var base: Vector2i = head.actor.cell
	for node: TesseraActor in chain():
		var key: Variant = _key_of(node)
		for c: Dictionary in carried:
			if not _same_key(c.get("key"), key):
				continue
			var follow: TFollow = follow_of(node)
			map.world.place_actor(node.actor, base + (c["offset"] as Vector2i), int(c["facing"]))
			var queue: Array[Vector3i] = []
			for e: Vector3i in c["queue"] as Array[Vector3i]:
				queue.append(Vector3i(e.x + base.x, e.y + base.y, e.z))
			follow.restore(base + (c["last"] as Vector2i), queue)
			follow.hidden = bool(c["hidden"])
			node.sync_view()
			break
