extends TTest

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SHEET: String = "res://templates/pokebw2/assets/emerald/step_effects/tall_grass.png"
const PRINTS: String = "res://templates/pokebw2/assets/emerald/step_effects/sand_footprints.png"


func run() -> void:
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/step_effects")
	DirAccess.make_dir_recursive_absolute(dir)
	TStepEffects.file = dir.path_join("step_effects.json")
	var grass: TStepEffects.Effect = TStepEffects.Effect.from_dictionary({"behavior": "tall_grass", "sheet": SHEET, "frame": [16, 16], "frames": 5, "seconds": 0.05, "front": true, "hold": true})
	var prints: TStepEffects.Effect = TStepEffects.Effect.from_dictionary({"behavior": "sand", "sheet": PRINTS, "frame": [16, 16], "frames": 1, "seconds": 0.05, "front": false, "linger": 0.4, "turn": true})
	var effects: Array[TStepEffects.Effect] = [grass, prints]
	check_eq(TStepEffects.write(TStepEffects.file, effects), OK, "file: written")
	var read: Array[TStepEffects.Effect] = TStepEffects.read(TStepEffects.file)
	check(read.size() == 2 and read[0].frames == 5 and read[0].hold and read[0].frame_size == Vector2i(16, 16), "file: read back")
	check(read.size() == 2 and is_equal_approx(read[1].linger, 0.4) and read[1].turn and read[0].linger == 0.0 and not read[0].turn
		and not grass.to_dictionary().has("linger"), "file: footprints linger and turn; the rest as before")
	var dry: TMapGrid = TMapGrid.new(Vector2i(2, 1), 16)
	dry.set_behavior(Vector2i(1, 0), TBehavior.DRY_GRASS)
	check(dry.is_tall_grass(Vector2i(1, 0)) and TBehavior.id_of("dry_grass") == TBehavior.DRY_GRASS and TBehavior.id_of("sand") == TBehavior.SAND
		and TBehavior.flags(TBehavior.SAND) == 0 and TDataTiles.label_of(TBehavior.DRY_GRASS) == "DRY\nGRAS", "dry grass is tall grass for every rule; sand has no rule")
	TStepEffects.load_effects()
	check(TStepEffects.for_behavior(TBehavior.TALL_GRASS) != null and TStepEffects.for_behavior(TBehavior.WATER) == null, "file: an effect per behavior")
	_test_kuronia()
	TGameBoot.ensure()
	var map: TesseraMap = (load(MAP) as PackedScene).instantiate() as TesseraMap
	root.add_child(map)
	current_scene = map
	await _frames(4)
	var player: TesseraPlayer = map.get_players()[0]
	var actor: TActor = player.actor
	var cell: Vector2i = Vector2i(30, 30)
	map.world.cell_entered.emit(actor, cell, TBehavior.TALL_GRASS)
	var sprites: Array[Node] = map.find_children("*", "TStepEffectSprite", false, false)
	check_eq(sprites.size(), 1, "map: stepping on tall grass plays its effect")
	if sprites.size() == 1:
		var sprite: TStepEffectSprite = sprites[0] as TStepEffectSprite
		check(sprite.position.y > map.cell_to_local(cell).y + 16.0, "map: drawn just in front of the character")
		actor.cell = cell
		await _wait(0.4)
		check(is_instance_valid(sprite) and sprite.region_rect.position.x == 64.0, "hold: the last frame stays while the character is on the cell")
		actor.cell = cell + Vector2i.RIGHT
		await _wait(0.1)
		check(not is_instance_valid(sprite), "hold: gone when the character leaves")
	var ripple: TStepEffects.Effect = TStepEffects.Effect.new()
	ripple.front = false
	ripple.frame_size = Vector2i(16, 16)
	var under: TStepEffectSprite = TStepEffectSprite.new()
	under.setup(ripple, actor, cell, map)
	check(under.position.y < map.cell_to_local(cell).y and is_equal_approx(under.position.y + under.offset.y, map.cell_to_local(cell).y - TStepEffectSprite.FRONT_NUDGE),
		"behind: sorted a cell higher, so a character stepping down into the cell stays over it, drawn on the cell")
	under.free()
	actor.facing = TDir.LEFT
	map.world.cell_entered.emit(actor, cell, TBehavior.SAND)
	var marks: Array[Node] = map.find_children("*", "TStepEffectSprite", false, false)
	check_eq(marks.size(), 1, "footprints: left on sand")
	if marks.size() == 1:
		var mark: TStepEffectSprite = marks[0] as TStepEffectSprite
		check(is_equal_approx(mark.rotation, PI / 2.0) and mark.position == map.cell_to_local(cell) + Vector2(8, 8) and mark.offset == Vector2(-8, -8),
			"footprints: centred on the cell, turned the way the character walks")
		var fading: bool = false
		for i: int in 600:
			await process_frame
			if not is_instance_valid(mark):
				break
			if mark.time > 0.25:
				fading = mark.modulate.a < 1.0 and mark.modulate.a > 0.0
				break
		check(fading, "footprints: they stay a while, fading")
		for i: int in 600:
			if not is_instance_valid(mark):
				break
			await process_frame
		check(not is_instance_valid(mark), "footprints: then gone")
	check(is_equal_approx(TStepEffectSprite.turn_of(TDir.UP), PI) and TStepEffectSprite.turn_of(TDir.DOWN) == 0.0 and is_equal_approx(TStepEffectSprite.turn_of(TDir.RIGHT), -PI / 2.0), "footprints: a turn for each way")
	map.world.cell_entered.emit(actor, cell, TBehavior.WATER)
	check(map.find_children("*", "TStepEffectSprite", false, false).is_empty(), "map: no effect where none is set")
	map.queue_free()
	await _frames(2)
	TProjectService.delete_dir(dir)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _wait(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


## Kuronia's own step effects: its game file names its sheets in its folder (tall grass as long and
## as fast as the template's, Emerald's, left as it was; dry grass, ripples on water, footprints on
## sand), and its template copies the file over the game's.
func _test_kuronia() -> void:
	var base: Array[TStepEffects.Effect] = TStepEffects.read("res://templates/pokebw2/data/step_effects.json")
	var own: Array[TStepEffects.Effect] = TStepEffects.read("res://addons/tessera_kuronia/template/data/step_effects.json")
	check(base.size() == 1 and base[0].sheet == "res://assets/emerald/step_effects/tall_grass.png", "kuronia: the template keeps Emerald's tall grass")
	var behaviors: PackedStringArray = PackedStringArray()
	var sheets_fit: bool = true
	for effect: TStepEffects.Effect in own:
		behaviors.append(effect.behavior)
		var picture: Texture2D = load(effect.sheet) as Texture2D
		sheets_fit = sheets_fit and effect.sheet.begins_with("res://addons/tessera_kuronia/") and TBehavior.id_of(effect.behavior) != TBehavior.NORMAL \
			and picture != null and picture.get_size() == Vector2(effect.frame_size.x * effect.frames, effect.frame_size.y)
	check(behaviors == PackedStringArray(["tall_grass", "dry_grass", "water", "sand"]) and sheets_fit, "kuronia: its own tall grass, dry grass, ripple and footprint sheets, frames in a row")
	if base.is_empty() or own.is_empty():
		return
	check(own[0].frames == base[0].frames and own[0].frame_size == base[0].frame_size and is_equal_approx(own[0].seconds, base[0].seconds) and own[0].front and own[0].hold,
		"kuronia: as many frames, as big and as fast, in front and held")
	var module: Script = load("res://addons/tessera_kuronia/app/module.gd") as Script
	var templates: Array[Dictionary] = (module.new() as TAppModule).project_templates() if module != null else ([] as Array[Dictionary])
	var overlays: Array = templates[0].get("overlays", []) as Array if not templates.is_empty() else []
	check(not overlays.is_empty() and overlays.back() == ["res://addons/tessera_kuronia/template", "."], "kuronia: its template's files go over the game's last")
