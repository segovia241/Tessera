extends TTest
## Soft ground (`deep_snow`, `mud`, `deep_sand`): the behaviors and their flag, the runtime's list
## (`TSoftGrounds.DEFAULT`), and on a small map made here the sinking, the slower steps, the footprints
## that fade and the splash, for the player, a character of the map and a follower.

const SHEET: String = "res://templates/pokebw2/assets/bw2/characters/bianca.png"
const SOFT_X: int = 4
const SNOW_Y: int = 1
const MUD_Y: int = 3
const SAND_Y: int = 5
const WALK_TICKS: int = 16

var map: TesseraMap = null
## Every step effect the map played, in order, kept after it is gone.
var made: Array[Dictionary] = []


func run() -> void:
	var cache: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/soft_ground")
	TSettings.user_path = cache.path_join("settings.cfg")
	TSave.directory = cache.path_join("saves")
	TStepEffects.file = cache.path_join("no_step_effects.json")
	TSoftGrounds.file = cache.path_join("no_soft_grounds.tres")
	TSoftGrounds.reload()
	TMapTravel.change_scenes = false
	TGameBoot.ensure()
	TSave.new_game()
	_test_behaviors()
	_test_list()
	map = _make_map()
	map.child_entered_tree.connect(_on_child)
	root.add_child(map)
	await process_frame
	await _test_player_and_follower()
	await _test_npc_in_mud()
	await _test_deep_sand()
	root.remove_child(map)
	map.queue_free()
	await process_frame
	TMapTravel.change_scenes = true


func _test_behaviors() -> void:
	var names: Dictionary[String, int] = {"deep_snow": TBehavior.DEEP_SNOW, "mud": TBehavior.MUD, "deep_sand": TBehavior.DEEP_SAND}
	for behavior_name: String in names:
		var id: int = names[behavior_name]
		check(TBehavior.id_of(behavior_name) == id and TBehavior.name_of(id) == behavior_name and TBehavior.from_value(behavior_name) == id,
			"%s: the name and the id %d resolve" % [behavior_name, id])
		check(TBehavior.flags(id) == TBehavior.F_SINK, "%s: soft ground, no other rule" % behavior_name)
	check(TBehavior.F_SINK < TBehavior.F_CUSTOM_START and TBehavior.F_CUSTOM_START < (1 << 31), "the modules' flags start after F_SINK")
	check(TDataTiles.label_of(TBehavior.DEEP_SNOW) == "DEEP\nSNOW" and TDataTiles.label_of(TBehavior.MUD) == "MUD"
		and TDataTiles.label_of(TBehavior.DEEP_SAND) == "DEEP\nSAND", "the editor labels them")
	var effect: TStepEffects.Effect = TStepEffects.Effect.from_dictionary({"behavior": "deep_snow", "sheet": "x", "directions": true})
	check(effect.directions and TStepEffects.Effect.from_dictionary(effect.to_dictionary()).directions, "step effects: a row per direction is kept in the file")


func _test_list() -> void:
	check_eq(TSoftGrounds.path(), TSoftGrounds.DEFAULT, "without a game list, the runtime's")
	var snow: TSoftGround = TSoftGrounds.for_behavior(TBehavior.DEEP_SNOW)
	var mud: TSoftGround = TSoftGrounds.for_behavior(TBehavior.MUD)
	var sand: TSoftGround = TSoftGrounds.for_behavior(TBehavior.DEEP_SAND)
	check(snow != null and mud != null and sand != null and TSoftGrounds.for_behavior(TBehavior.SAND) == null, "a soft ground for each of the three")
	if snow == null or mud == null or sand == null:
		return
	check(snow.sink_depth == 10 and mud.sink_depth == 6 and sand.sink_depth == 7 and mud.sink_depth < snow.sink_depth,
		"sunk: deep snow 10, mud 6, deep sand 7 (Black 2 / White 2)")
	check(is_equal_approx(snow.speed_factor, 0.5) and is_equal_approx(mud.speed_factor, 0.75) and is_equal_approx(sand.speed_factor, 1.0),
		"speed: deep snow half, mud three quarters, deep sand as anywhere")
	var snow_marks: TStepEffects.Effect = snow.footprint_effect()
	var tracks: TStepEffects.Effect = sand.footprint_effect()
	var ripple: TStepEffects.Effect = mud.splash_effect()
	check(snow_marks != null and snow_marks.directions and snow_marks.texture != null and snow_marks.texture.get_size() == Vector2(16, 64)
		and is_equal_approx(snow_marks.seconds, 0.53) and is_equal_approx(snow_marks.linger, 0.53), "deep snow: footprints, a row per way, 0.53 s and 0.53 s fading")
	check(tracks != null and tracks.directions and tracks.texture != null and tracks.texture.get_size() == Vector2(16, 64), "deep sand: tracks")
	check(ripple != null and ripple.frames == 4 and ripple.texture != null and ripple.texture.get_size() == Vector2(64, 16)
		and is_equal_approx(ripple.seconds, 0.1) and not ripple.front and ripple.on_arrival and ripple.shift == Vector2(0, 6) and mud.footprint_effect() == null, "mud: a ripple of 4 frames under the character, no footprints")
	var plain: TSoftGround = TSoftGround.new()
	plain.behavior = "deep_snow"
	plain.footprints = true
	plain.footprint_color = Color(0.2, 0.3, 0.4)
	var made: TStepEffects.Effect = plain.footprint_effect()
	var image: Image = made.texture.get_image() if made != null and made.texture != null else null
	check(image != null and made.turn and _near(image.get_pixel(5, 2), Color(0.2, 0.3, 0.4)) and image.get_pixel(0, 0).a == 0.0,
		"without a sheet, prints of the colour are made, turned with the walk")


func _test_player_and_follower() -> void:
	var player: TesseraPlayer = map.get_node("Player") as TesseraPlayer
	var ally: TesseraActor = map.get_node("Ally") as TesseraActor
	var line: TFollowers = TFollowers.attach(map)
	check(line != null and line.pair_set(ally, false), "the ally follows the player")
	var base_y: float = player.body_sprite().position.y
	check_eq(await _step(player.actor, TDir.RIGHT), WALK_TICKS, "player: a step on normal ground takes 16 ticks")
	check_eq(player.shown_sink(), 0, "player: not sunk on normal ground")
	var mid: Array[int] = []
	var ticks: int = await _step(player.actor, TDir.RIGHT, mid)
	check_eq(ticks, WALK_TICKS * 2, "player: the step into deep snow takes twice as long")
	var half: int = mid[mid.size() >> 1] if not mid.is_empty() else -1
	check(mid.size() > 2 and mid[0] < 10 and half > 0 and half < 10, "player: sinks row by row while stepping in (%s)" % str(mid))
	check_eq(player.shown_sink(), 10, "player: sunk 10 rows in deep snow")
	var material: ShaderMaterial = player.body_sprite().material as ShaderMaterial
	check(material != null and is_equal_approx(float(material.get_shader_parameter(&"depth")), 10.0)
		and is_equal_approx(float(material.get_shader_parameter(&"edge")), 2.0), "player: drawn by the sink shader, 10 rows hidden, a soft edge of 2")
	check(is_equal_approx(player.body_sprite().position.y, base_y + 10.0), "player: drawn 10 pixels lower")
	map.world.force_step(player.actor, TDir.RIGHT, TMotion.WALK)
	var snow_marks: Array[Dictionary] = _made_at(Vector2i(SOFT_X, SNOW_Y), player.actor)
	check_eq(snow_marks.size(), 1, "player: a footprint on the snow cell it walks off")
	if snow_marks.size() == 1:
		var mark: TStepEffectSprite = snow_marks[0]["sprite"] as TStepEffectSprite
		check(mark.row == TDir.RIGHT - 1 and mark.region_rect.position.y == 48.0 and not mark.effect.front, "footprint: the row for walking right, under the characters")
		await _seconds(0.3)
		check(is_instance_valid(mark) and is_equal_approx(mark.modulate.a, 1.0), "footprint: still there after 0.3 s")
		await _seconds(0.5)
		check(is_instance_valid(mark) and mark.modulate.a < 1.0 and mark.modulate.a > 0.0, "footprint: fading after its 0.53 s")
		await _seconds(0.4)
		check(not is_instance_valid(mark), "footprint: gone after 0.53 + 0.53 s")
	await _ticks(WALK_TICKS * 2)
	var follower: TActor = ally.actor
	for i: int in 3:
		await _step(player.actor, TDir.RIGHT)
	await _ticks(WALK_TICKS * 2)
	check(follower.follower and follower.cell.x >= SOFT_X + 1 and follower.cell.y == SNOW_Y, "follower: walked into the snow behind the player (%s)" % str(follower.cell))
	check_eq(ally.shown_sink(), 10, "follower: sunk 10 rows too")
	check(not _made_at(Vector2i(SOFT_X, SNOW_Y), follower).is_empty(), "follower: leaves its footprints too")
	map.world.force_step(player.actor, TDir.RIGHT, TMotion.WALK)
	await _ticks(2)
	check(follower.is_moving() and is_equal_approx(follower.motion_rate, 0.5), "follower: walks at half speed in the snow")
	await _ticks(WALK_TICKS * 3)


func _test_npc_in_mud() -> void:
	var walker: TesseraActor = map.get_node("Walker") as TesseraActor
	var a: TActor = walker.actor
	check_eq(await _step(a, TDir.RIGHT), WALK_TICKS, "npc: a step on normal ground takes 16 ticks")
	var ticks: int = await _step(a, TDir.RIGHT)
	check_eq(ticks, ceili(WALK_TICKS / 0.75), "npc: the step into mud takes 4/3 as long")
	check_eq(walker.shown_sink(), 6, "npc: sunk 6 rows in mud")
	var splashes: Array[Dictionary] = _made_at(Vector2i(SOFT_X, MUD_Y), a)
	check(splashes.size() == 1 and splashes[0]["effect"] == TSoftGrounds.for_behavior(TBehavior.MUD).splash_effect(), "npc: a ripple where it stepped into the mud")
	map.world.force_step(a, TDir.RIGHT, TMotion.WALK)
	await _ticks(4)
	var ahead: Array[Dictionary] = _made_at(Vector2i(SOFT_X + 1, MUD_Y), a)
	var ring: TStepEffectSprite = ahead[0]["sprite"] as TStepEffectSprite if ahead.size() == 1 else null
	check(ring != null and not ring.visible and ring.time == 0.0, "mud: the ripple waits, unseen, while the character steps in")
	while a.is_moving():
		await _ticks(1)
	await process_frame
	check(ring != null and is_instance_valid(ring) and ring.visible and ring.time > 0.0, "mud: and plays once it has arrived")
	check_eq(_made_at(Vector2i(SOFT_X, MUD_Y), a).size(), 1, "mud: no footprint left behind")
	check_eq(_made_at(Vector2i(SOFT_X + 1, MUD_Y), a).size(), 1, "npc: a ripple at each step")


func _test_deep_sand() -> void:
	var digger: TesseraActor = map.get_node("Digger") as TesseraActor
	var a: TActor = digger.actor
	await _step(a, TDir.RIGHT)
	check_eq(await _step(a, TDir.RIGHT), WALK_TICKS, "deep sand: not slower")
	check_eq(digger.shown_sink(), 7, "deep sand: sunk 7 rows")
	await _step(a, TDir.RIGHT)
	var tracks: Array[Dictionary] = _made_at(Vector2i(SOFT_X, SAND_Y), a)
	check(tracks.size() == 1 and tracks[0]["effect"] == TSoftGrounds.for_behavior(TBehavior.DEEP_SAND).footprint_effect(),
		"deep sand: tracks on the cell walked off")
	await _step(a, TDir.LEFT)
	await _step(a, TDir.LEFT)
	await _step(a, TDir.LEFT)
	check_eq(digger.shown_sink(), 0, "back on normal ground: not sunk")
	check(digger.body_sprite().material == null, "back on normal ground: no shader")
	map.world.force_step(a, TDir.LEFT, TMotion.WALK)
	await _ticks(1)
	check(a.is_moving() and is_equal_approx(a.motion_rate, 1.0), "a step between two normal cells is not slowed")


func _on_child(child: Node) -> void:
	var sprite: TStepEffectSprite = child as TStepEffectSprite
	if sprite != null:
		made.append({"sprite": sprite, "cell": sprite.cell, "actor": sprite.actor, "effect": sprite.effect})


## Starts a step and ticks the map until it ends; returns the ticks it took. `sinks` gets the sink
## of the character's node at each tick.
func _step(a: TActor, dir: int, sinks: Array[int] = []) -> int:
	map.world.force_step(a, dir, TMotion.WALK)
	var node: TesseraActor = map.node_for_actor(a)
	var ticks: int = 0
	while a.is_moving() and ticks < 200:
		map.tick()
		ticks += 1
		sinks.append(node.shown_sink())
		await process_frame
	return ticks


func _near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01 and absf(a.a - b.a) < 0.01


func _ticks(n: int) -> void:
	for i: int in n:
		map.tick()
		await process_frame


func _seconds(seconds: float) -> void:
	var frames: int = roundi(seconds * 60.0)
	for i: int in frames:
		await process_frame


## The step effects played on `cell` for `a`, also the ones already gone (only their place is read
## then).
func _made_at(cell: Vector2i, a: TActor) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for record: Dictionary in made:
		if record["cell"] == cell and record["actor"] == a:
			out.append(record)
	return out


func _make_map() -> TesseraMap:
	var tiles: TileSet = TileSet.new()
	tiles.tile_size = Vector2i(16, 16)
	tiles.add_custom_data_layer()
	tiles.set_custom_data_layer_name(0, "behavior")
	tiles.set_custom_data_layer_type(0, TYPE_STRING)
	var atlas: TileSetAtlasSource = TileSetAtlasSource.new()
	atlas.texture = ImageTexture.create_from_image(Image.create(64, 16, false, Image.FORMAT_RGBA8))
	atlas.texture_region_size = Vector2i(16, 16)
	tiles.add_source(atlas, 0)
	var behaviors: PackedStringArray = ["", "deep_snow", "mud", "deep_sand"]
	for i: int in behaviors.size():
		atlas.create_tile(Vector2i(i, 0))
		if not behaviors[i].is_empty():
			atlas.get_tile_data(Vector2i(i, 0), 0).set_custom_data("behavior", behaviors[i])
	var made: TesseraMap = TesseraMap.new()
	made.name = &"Map"
	made.scene_file_path = "res://tests/soft_ground.tscn"
	made.auto_tick = false
	made.properties = TMapProperties.new()
	var ground: TileMapLayer = TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = tiles
	made.add_child(ground)
	var lanes: Dictionary[int, int] = {SNOW_Y: 1, MUD_Y: 2, SAND_Y: 3}
	for y: int in 7:
		for x: int in 16:
			var tile: int = lanes.get(y, 0) if x >= SOFT_X else 0
			ground.set_cell(Vector2i(x, y), 0, Vector2i(tile, 0))
	var player: TesseraPlayer = TesseraPlayer.new()
	player.name = &"Player"
	player.camera_follow = false
	player.menu_on_action = false
	player.facing = TDir.RIGHT
	player.sheet = load(SHEET) as Texture2D
	player.position = Vector2(2 * 16 + 8, SNOW_Y * 16 + 16)
	made.add_child(player)
	var people: Dictionary[String, Vector2i] = {"Ally": Vector2i(1, SNOW_Y), "Walker": Vector2i(2, MUD_Y), "Digger": Vector2i(2, SAND_Y)}
	for person: String in people:
		var node: TesseraActor = TesseraActor.new()
		node.name = person
		node.sheet = load(SHEET) as Texture2D
		node.facing = TDir.RIGHT
		node.position = Vector2(people[person].x * 16 + 8, people[person].y * 16 + 16)
		made.add_child(node)
	return made
