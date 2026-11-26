extends TTest

const EVS: String = "||85,85,85,85,85,85||||"
const WALL: String = "Blissey||leftovers|naturalcure|softboiled" + EVS + "1|"
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"

var viewport: SubViewport
var scene: TBattleScene
var session: TBattleSession
var client: TBattleLocalClient
var driver: TSceneDriver


func run() -> void:
	await _test_rooms()
	await _test_terrains()
	for i: int in 10:
		await process_frame
	check_eq(TShowdownEngine.open_battles(), 0, "no battle is left open")


func _open(moves: String) -> void:
	viewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	scene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.presenter.speed = 8.0
	var caster: String = "Castform||leftovers|forecast|%s%s100|" % [moves, EVS]
	session = TBattleSession.new(TBattleSetup.vs_ai(caster, WALL, TBattleBackend.SINGLES, "Nate", "Rival"))
	client = session.client("p1")
	scene.bind(client)
	driver = TSceneDriver.new(self, scene)
	session.start()


func _close() -> void:
	client.forfeit()
	var limit: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < limit and (not scene.ended or session.has_thread()):
		await process_frame
	session.close()
	viewport.queue_free()
	await process_frame
	await process_frame


func _layout() -> Node:
	var slot: TBattleSlot = scene.slot_for("p1a")
	return slot.get_parent() if slot != null else null


func _children_of(type_name: String) -> Array[Node]:
	var found: Array[Node] = []
	var layout: Node = _layout()
	if layout == null:
		return found
	for child: Node in layout.get_children():
		if child.is_queued_for_deletion():
			continue
		if (type_name == "room" and child is TBattleRoomEffect) or (type_name == "terrain" and child is TBattleTerrainEffect) or String(child.name).begins_with(type_name):
			found.append(child)
	return found


## Plays `turns` moves, one per turn, calling `watch` every frame.
func _play(turns: int, watch: Callable) -> void:
	var choices: int = 0
	var limit: int = Time.get_ticks_msec() + 90000
	while choices <= turns and not scene.ended and Time.get_ticks_msec() < limit:
		await process_frame
		watch.call()
		if scene.is_choosing() and not scene.presenter.is_busy():
			if client.last_request != null and client.last_request.kind == TBattleRequest.Kind.TEAM_PREVIEW:
				driver.perform("default")
			else:
				choices += 1
				if choices <= turns:
					driver.perform("move %d" % choices)


func _test_rooms() -> void:
	await _open("trickroom,wonderroom,magicroom,gravity")
	var seen: PackedStringArray = PackedStringArray()
	var shown: Dictionary[String, bool] = {}
	var black: Dictionary[String, float] = {}
	var hidden: Dictionary[String, bool] = {}
	var under: Dictionary[String, bool] = {}
	var early: Dictionary[String, bool] = {}
	var texts: Dictionary[String, String] = {"trick_room": "The dimensions were twisted!", "wonder_room": "Wonder Room took effect!", "magic_room": "Magic Room took effect!"}
	var watch: Callable = func() -> void:
		for node: Node in _children_of("room"):
			var room: TBattleRoomEffect = node as TBattleRoomEffect
			var id: String = room.background.resource_path.get_file().get_basename()
			if not seen.has(id):
				seen.append(id)
			black[id] = maxf(black.get(id, 0.0), room.blackness())
			if room.showing_room():
				shown[id] = true
				var near: TBattleSlot = scene.slot_for("p1a")
				var far: TBattleSlot = scene.slot_for("p2a")
				hidden[id] = hidden.get(id, false) or not near.is_visible_in_tree() or not far.is_visible_in_tree() or not near.sprite.visible or not far.sprite.visible
				var room_layer: Node = _children_of("RoomBackground")[0]
				under[id] = under.get(id, true) and room_layer.get_index() < near.get_index() and room_layer.get_index() < far.get_index()
			early[id] = early.get(id, false) or scene.presenter.messages.has(texts.get(id, ""))
	var near_rest: Vector2 = Vector2.ZERO
	await _play(1, watch)
	near_rest = scene.slot_for("p1a").position
	await _play(4, watch)
	check_eq(seen, PackedStringArray(["trick_room", "wonder_room", "magic_room"]), "rooms: each room plays its own animation, in order; Gravity has none")
	for id: String in ["trick_room", "wonder_room", "magic_room"]:
		check(shown.get(id, false), "rooms: %s shows its background" % id)
		check(is_equal_approx(black.get(id, 0.0), 1.0), "rooms: %s fades through black" % id)
		check(not early.get(id, true), "rooms: %s plays before its message" % id)
		check(scene.presenter.messages.has(texts[id]), "rooms: %s message shown" % id)
	for id: String in ["trick_room", "wonder_room", "magic_room"]:
		check(not hidden.get(id, true), "rooms: the Pokémon stay in view during %s" % id)
		check(under.get(id, false), "rooms: %s is drawn under the Pokémon" % id)
	check(scene.presenter.messages.has("Gravity intensified!") or _has_part(scene.presenter.messages, "Gravity"), "rooms: Gravity only has its message")
	check(_children_of("room").is_empty() and _children_of("RoomBackground").is_empty(), "rooms: nothing left on the stage")
	var near: TBattleSlot = scene.slot_for("p1a")
	check(near.visible and scene.slot_for("p2a").visible and is_equal_approx(near.modulate.a, 1.0), "rooms: the Pokémon are back to normal")
	check(near.position.is_equal_approx(near_rest), "rooms: the Pokémon are back in their places")
	await _close()


func _has_part(messages: PackedStringArray, part: String) -> bool:
	for message: String in messages:
		if message.contains(part):
			return true
	return false


func _test_terrains() -> void:
	await _open("electricterrain,grassyterrain,mistyterrain,psychicterrain")
	var modes: PackedInt32Array = PackedInt32Array()
	var pulses: Dictionary[int, float] = {}
	var most: Array[int] = [0]
	var watch: Callable = func() -> void:
		var running: Array[Node] = _children_of("terrain")
		most[0] = maxi(most[0], running.size())
		for node: Node in running:
			var terrain: TBattleTerrainEffect = node as TBattleTerrainEffect
			if modes.is_empty() or modes[modes.size() - 1] != terrain.mode:
				modes.append(terrain.mode)
			pulses[terrain.mode] = maxf(pulses.get(terrain.mode, 0.0), terrain.pulse())
	await _play(4, watch)
	check_eq(modes, PackedInt32Array([0, 1, 2, 3]), "terrains: electric, grassy, misty and psychic play in order")
	check_eq(most[0], 1, "terrains: a new terrain replaces the one on the ground")
	for mode: int in 4:
		check(pulses.get(mode, 0.0) > 0.9, "terrains: mode %d flares when it starts" % mode)
	var effects: TBattleEffects = scene.presenter.effects
	var psychic: TBattleTerrainEffect = effects.field_effect("psychicterrain") as TBattleTerrainEffect
	check(psychic != null and effects.field_effect("electricterrain") == null, "terrains: only the last terrain is kept")
	if psychic != null:
		check(is_equal_approx(psychic.amount(), psychic.rest_amount), "terrains: it stays on the ground, dimmer")
		check_eq(_children_of("TerrainGround").size(), 1, "terrains: one ground layer")
		check_eq(psychic.patch_count(), 2, "terrains: one patch per position of the field")
		check(psychic.patch_center(0).is_equal_approx(scene.slot_for("p2a").position) and psychic.patch_center(1).is_equal_approx(scene.slot_for("p1a").position), "terrains: each patch is centred on a Pokémon's feet, whatever the backdrop is")
		check(psychic.get_index() > scene.slot_for("p1a").get_index() and _children_of("TerrainGround")[0].get_index() < scene.slot_for("p2a").get_index(), "terrains: the ground is drawn under the Pokémon")
	for text: String in ["An electric current ran across the battlefield!", "Grass grew to cover the battlefield!", "Mist swirled around the battlefield!", "The battlefield got weird!"]:
		check(scene.presenter.messages.has(text), "terrains: message shown (%s)" % text)
	await effects.field("psychicterrain", false, _layout() as Node2D)
	await process_frame
	check(effects.field_effect("psychicterrain") == null and _children_of("terrain").is_empty() and _children_of("TerrainGround").is_empty(), "terrains: it fades out and leaves nothing when the terrain ends")
	await _close()
