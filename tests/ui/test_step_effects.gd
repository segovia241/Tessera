extends TTest

const MAP: String = "res://tests/fixtures/pokebw2_maps/maps/test_map.tscn"
const SHEET: String = "res://templates/pokebw2/assets/emerald/step_effects/tall_grass.png"


func run() -> void:
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/step_effects")
	DirAccess.make_dir_recursive_absolute(dir)
	TStepEffects.file = dir.path_join("step_effects.json")
	var grass: TStepEffects.Effect = TStepEffects.Effect.from_dictionary({"behavior": "tall_grass", "sheet": SHEET, "frame": [16, 16], "frames": 5, "seconds": 0.05, "front": true, "hold": true})
	var effects: Array[TStepEffects.Effect] = [grass]
	check_eq(TStepEffects.write(TStepEffects.file, effects), OK, "file: written")
	var read: Array[TStepEffects.Effect] = TStepEffects.read(TStepEffects.file)
	check(read.size() == 1 and read[0].frames == 5 and read[0].hold and read[0].frame_size == Vector2i(16, 16), "file: read back")
	TStepEffects.load_effects()
	check(TStepEffects.for_behavior(TBehavior.TALL_GRASS) != null and TStepEffects.for_behavior(TBehavior.WATER) == null, "file: an effect per behavior")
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
