extends TTest

const SPRITES_DIR: String = "res://addons/tessera_pokebw2/battle/sprites/"
const ANIMATED: String = "res://templates/pokebw2/assets/bw2/pokemon/animated"
const ICONS: String = "res://templates/pokebw2/assets/bw2/pokemon/icons"
const SCENE_PATH: String = "res://addons/tessera_pokebw2/battle/scene/battle_scene.tscn"
const PLACEHOLDER_FRONT: String = "res://addons/tessera_pokebw2/battle/scene/art/placeholder_front.svg"
const PLACEHOLDER_BACK: String = "res://addons/tessera_pokebw2/battle/scene/art/placeholder_back.svg"


func run() -> void:
	await process_frame
	var orphans_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_test_rules()
	var provider: TBattleSpriteProvider = _provider()
	_test_timeline(provider)
	_test_resolution(provider)
	_test_sheets_without_timeline(provider)
	await _test_sprite(provider)
	await _test_scene()
	for i: int in 4:
		await process_frame
	var orphans_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	check_eq(orphans_after, orphans_before, "no orphan nodes")


func _provider() -> TBattleSpriteProvider:
	var provider: TBattleSpriteProvider = TBattleSpriteProvider.new()
	provider.animated_dirs = PackedStringArray([ANIMATED])
	provider.icon_dirs = PackedStringArray([ICONS])
	provider.placeholder_front = load(PLACEHOLDER_FRONT) as Texture2D
	provider.placeholder_back = load(PLACEHOLDER_BACK) as Texture2D
	return provider


func _test_rules() -> void:
	var dir: DirAccess = DirAccess.open(SPRITES_DIR)
	var scripts: int = 0
	for file: String in dir.get_files():
		if file.ends_with(".gd"):
			scripts += 1
			var text: String = FileAccess.get_file_as_string(SPRITES_DIR + file)
			check(not text.contains("@tool"), file + " has no @tool")
			check(not text.contains(":="), file + " has no inferred declarations")
	check(scripts >= 4, "sprite scripts found")


func _reference_frame_at(meta: Dictionary, frames: int, seconds: float) -> int:
	if frames <= 1:
		return 0
	var sequence: Dictionary = (meta["sequences"] as Array)[0] as Dictionary
	var timeline: Array = sequence["frames"] as Array
	var tick: int = int(seconds * float(meta.get("fps", 60.0)) + 0.0001)
	var total: int = 0
	for entry: Variant in timeline:
		total += int((entry as Array)[1])
	if total <= 0:
		return int((timeline[0] as Array)[0])
	if tick >= total:
		if not bool(sequence.get("loop", true)):
			return int((timeline[timeline.size() - 1] as Array)[0])
		var start: int = 0
		for i: int in int(sequence.get("loop_start", 0)):
			start += int((timeline[i] as Array)[1])
		var span: int = total - start
		tick = start + (tick - start) % span if span > 0 else total - 1
	for entry: Variant in timeline:
		tick -= int((entry as Array)[1])
		if tick < 0:
			return int((entry as Array)[0])
	return int((timeline[timeline.size() - 1] as Array)[0])


func _test_timeline(provider: TBattleSpriteProvider) -> void:
	var front: TSpeciesSheet = provider.sheet("Pikachu", false)
	check(front.animated and front.has_timeline(), "pikachu front is an animated sheet with its timeline")
	check_eq(front.texture.resource_path, ANIMATED + "/pikachu/front.png", "pikachu front path")
	check_eq(front.frame_size, Vector2i(52, 46), "pikachu front cell size from front.json")
	check_eq(front.hframes, 7, "pikachu front columns")
	check_eq(front.vframes, 7, "pikachu front rows")
	check_eq(front.frames, 47, "pikachu front frames with content")
	check_eq(front.origin, Vector2i(16, 47), "pikachu front MCSS origin")
	check(is_equal_approx(front.cycle_time(), 5.8), "pikachu front loop lasts 348 ticks (%f)" % front.cycle_time())
	check_eq(front.display_scale, 2.0, "animated sheets shown at x2, a whole number")
	var expected: Array[Vector2] = [Vector2(0.0, 0), Vector2(0.1, 1), Vector2(0.25, 2), Vector2(1.0, 10),
		Vector2(2.5, 24), Vector2(4.0, 37), Vector2(5.8, 0), Vector2(6.35, 5), Vector2(12.34, 7)]
	for pair: Vector2 in expected:
		check_eq(front.frame_at(pair.x), int(pair.y), "pikachu front frame at %.2f s" % pair.x)
	var back: TSpeciesSheet = provider.sheet("Pikachu", true)
	check_eq(back.frame_at(2.5), 25, "pikachu back frame at 2.5 s")
	check_eq(back.frame_at(4.0), 39, "pikachu back frame at 4 s")
	for entry: Array in [["pikachu", false], ["pikachu", true], ["charizard", false], ["charizard", true],
			["lucario", false], ["lucario", true], ["eevee", false], ["eevee", true]]:
		var sheet: TSpeciesSheet = provider.sheet(String(entry[0]), bool(entry[1]))
		var meta: Dictionary = TSpeciesSheets.read_meta(sheet.texture.resource_path)
		var mismatches: int = 0
		for step: int in 900:
			var seconds: float = float(step) / 60.0 + 0.004
			if sheet.frame_at(seconds) != _reference_frame_at(meta, sheet.frames, seconds):
				mismatches += 1
		check_eq(mismatches, 0, "%s %s: every tick over 15 s matches NoomEngine's frame_at" % [entry[0], "back" if entry[1] else "front"])


func _test_resolution(provider: TBattleSpriteProvider) -> void:
	check_eq(provider.sheet("Charizard-Mega-X", false).texture.resource_path, ANIMATED + "/charizardmegax/front.png", "Charizard-Mega-X resolves to charizardmegax")
	check_eq(provider.sheet("charizardgmax", true).texture.resource_path, ANIMATED + "/charizardgmax/back.png", "charizardgmax back")
	check_eq(provider.sheet("Charizard-Gmax", false, true).texture.resource_path, ANIMATED + "/charizardgmax/front_shiny.png", "Charizard-Gmax shiny")
	check_eq(provider.sheet("Charizard-Mega-Y", false).texture.resource_path, ANIMATED + "/charizard/front.png", "a form without a sheet uses its base species")
	check_eq(provider.sheet("Lucario-Mega", true).texture.resource_path, ANIMATED + "/lucariomega/back.png", "Lucario-Mega back")
	check_eq(provider.sheet("Pikachu", true, false, true).texture.resource_path, ANIMATED + "/pikachu/back_female.png", "female pikachu back")
	check_eq(provider.sheet("Pikachu", false, true, true).texture.resource_path, ANIMATED + "/pikachu/front_female_shiny.png", "female shiny pikachu")
	check_eq(provider.sheet("Eevee", false, false, true).texture.resource_path, ANIMATED + "/eevee/front.png", "female without its own sheet uses the normal one")
	check(provider.sheet("Pikachu", false) == provider.sheet("pikachu", false), "sheets are cached and shared by name and id")
	var shiny: TSpeciesSheet = provider.sheet("Pikachu", false, true)
	check(shiny.texture.resource_path.ends_with("front_shiny.png") and shiny.frame_size == Vector2i(52, 46), "shiny sheet uses front.json")
	var missing: TSpeciesSheet = provider.sheet("Blissey", false)
	check(not missing.animated and missing.texture == provider.placeholder_front, "a species without a sheet falls back to the placeholder")
	check(provider.tint("blissey", missing.texture) != Color.WHITE, "the fallback is tinted per species")
	check(provider.sheet("Blissey", true).texture == provider.placeholder_back, "back fallback")
	check_eq(missing.feet_offset(), Vector2(-48.0, -96.0), "still sheets stand on their bottom center")
	check(provider.has_own_sheet("Charizard-Gmax", false) and not provider.has_own_sheet("Charizard-Mega-Y", false), "own sheets told from base fallbacks")
	var icon: Texture2D = provider.icon("Pikachu")
	check(icon != null and icon.get_size() == Vector2(32.0, 32.0), "icon is the first 32x32 frame, 1:1 as B2W2")
	check(provider.icon("Notamon") == null, "no icon without a file")
	var still: Texture2D = provider.still("Pikachu", false)
	check(still is AtlasTexture and still.get_size() == Vector2(provider.sheet("Pikachu", false).used.size), "still frame cut to the used box")
	provider.use_animated = false
	provider.clear_cache()
	check(not provider.sheet("Pikachu", false).animated, "use_animated off skips sheets")
	provider.use_animated = true
	provider.clear_cache()


func _test_sheets_without_timeline(provider: TBattleSpriteProvider) -> void:
	var mega: TSpeciesSheet = provider.sheet("Charizard-Mega-X", false)
	check(mega.animated and not mega.has_timeline(), "charizardmegax has no .json")
	check_eq(mega.frame_size, Vector2i(160, 160), "sheets without .json use 160 px cells")
	check_eq(mega.hframes, 37, "charizardmegax columns")
	check_eq(mega.vframes, 3, "charizardmegax rows")
	check(mega.frames > 1 and mega.frames <= 111, "charizardmegax frames with content (%d)" % mega.frames)
	check_eq(mega.frame_at(0.13), 1, "one frame every 0.12 s without a timeline")
	check_eq(mega.frame_at(0.12 * float(mega.frames) + 0.01), 0, "and it loops")
	var primal: TSpeciesSheet = provider.sheet("Groudon-Primal", true)
	check(primal.animated and primal.frames == 1 and primal.frame_size == Vector2i(96, 96), "a 96 px image is one frame")
	check_eq(primal.frame_at(3.0), 0, "one frame never changes")
	var gmax: TSpeciesSheet = provider.sheet("Charizard-Gmax", false)
	check(gmax.used.size.x > 0 and gmax.used.size.x <= 160, "used box found by scanning the image")


func _test_sprite(provider: TBattleSpriteProvider) -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	var sprite: TAnimatedSpeciesSprite = TAnimatedSpeciesSprite.new()
	var shadow: TSpeciesShadow = TSpeciesShadow.new()
	sprite.shadow = shadow
	sprite.add_child(shadow)
	holder.add_child(sprite)
	var sheet: TSpeciesSheet = provider.sheet("Pikachu", false)
	sprite.setup(sheet)
	check(not sprite.centered and sprite.region_enabled and sprite.region_filter_clip_enabled and sprite.shown_frame == 0 and sprite.region_rect == sheet.frame_rect(0), "setup shows the first cell as a region clipped to it")
	var box: Rect2i = sheet.used
	check(is_equal_approx(sprite.offset.y + float(box.position.y + box.size.y), 0.0), "feet (bottom of the used box) on the origin")
	check(is_equal_approx(sprite.offset.x + float(box.position.x) + float(box.size.x) / 2.0, 0.0), "used box centered on the origin")
	check(sprite.is_processing(), "processes while animating")
	check(shadow.texture == sprite.texture and shadow.region_rect == sprite.region_rect and shadow.region_filter_clip_enabled and shadow.offset == sprite.offset, "shadow copies the sheet")
	sprite._process(1.0)
	check_eq(sprite.shown_frame, 10, "one second in, frame 10 as NoomEngine")
	check_eq(shadow.region_rect, sheet.frame_rect(10), "shadow follows the frame")
	sprite._process(5.0)
	check_eq(sprite.loops, 1, "loops counts full cycles")
	sprite.restart()
	check(sprite.shown_frame == 0 and sprite.loops == 0, "restart goes back to the first frame")
	sprite.speed = 2.0
	sprite._process(0.5)
	check_eq(sprite.shown_frame, 10, "speed doubles the pace")
	sprite.speed = 1.0
	var cell: Rect2 = sheet.frame_rect(10)
	sprite.freeze()
	check(not sprite.playing and not sprite.is_processing(), "freeze stops the animation")
	check(sprite.region_enabled and sprite.region_rect == cell, "freeze keeps the current frame as a region")
	check(shadow.region_enabled and shadow.region_rect == cell, "shadow keeps the frozen frame")
	sprite.setup(sheet)
	check(sprite.region_rect == sheet.frame_rect(0) and sprite.playing and sprite.is_processing(), "setup again plays from the start")
	sprite.visible = false
	check(not sprite.is_processing(), "hidden sprites do not process")
	sprite.visible = true
	check(sprite.is_processing(), "shown again, it processes")
	sprite.setup(provider.sheet("Blissey", false))
	check(not sprite.is_processing() and not sprite.is_animated(), "still sheets do not process")
	check_eq(sprite.offset, Vector2(-48.0, -96.0), "still sprite stands on the origin")
	sprite.setup(provider.sheet("Groudon-Primal", true))
	check(not sprite.is_processing(), "one-frame sheets do not process")
	sprite.setup(null)
	check(sprite.texture == null and not shadow.visible, "null clears sprite and shadow")
	holder.queue_free()
	await process_frame


func _client() -> TSceneScriptClient:
	var client: TSceneScriptClient = TSceneScriptClient.new()
	client.side = "p1"
	client.format = "gen9customgame"
	return client


func _events(lines: Array[String]) -> Array[TBattleEvent]:
	var events: Array[TBattleEvent] = []
	for line: String in lines:
		events.append(TBattleEvent.parse(line))
	return events


func _test_scene() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(640, 360)
	root.add_child(viewport)
	var scene: TBattleScene = (load(SCENE_PATH) as PackedScene).instantiate() as TBattleScene
	viewport.add_child(scene)
	scene.sprite_provider.clear_cache()
	scene.presenter.speed = 0.0
	var client: TSceneScriptClient = _client()
	scene.bind(client)
	scene.presenter.enqueue(_events(["|player|p1|Red||", "|player|p2|Blue||", "|gametype|singles", "|start",
		"|switch|p1a: Pikachu|Pikachu, F|100/100", "|switch|p2a: Charizard|Charizard, M, shiny|100/100", "|turn|1"]))
	await process_frame
	var near: TBattleSlot = scene.slot_for("p1a")
	var far: TBattleSlot = scene.slot_for("p2a")
	var near_sprite: TAnimatedSpeciesSprite = near.sprite as TAnimatedSpeciesSprite
	var far_sprite: TAnimatedSpeciesSprite = far.sprite as TAnimatedSpeciesSprite
	check(near_sprite != null and far_sprite != null, "slot sprites are TAnimatedSpeciesSprite")
	check_eq(near_sprite.texture.resource_path.get_file(), "back_female.png", "near side shows the back sheet (female)")
	check(far_sprite.texture.resource_path.ends_with("/charizard/front_shiny.png"), "far side shows the shiny front sheet")
	var near_size: Vector2 = Vector2(2, 2) * near.sprite_scale
	check(near_sprite.scale.is_equal_approx(near_size) and near.rest_scale.is_equal_approx(Vector2.ONE), "animated sheet shown at x2 times the slot's sprite_scale")
	check(near_sprite.is_processing() and far_sprite.is_processing(), "both animate")
	check(near.shadow is TSpeciesShadow and (near.shadow as Sprite2D).texture == near_sprite.texture, "shadow copies the near sprite")
	check(near_sprite.self_modulate == Color.WHITE, "real sheets are not tinted")
	scene.presenter.enqueue(_events(["|detailschange|p2a: Charizard|Charizard-Mega-X, M, shiny", "|-mega|p2a: Charizard|Charizard|Charizardite X"]))
	await process_frame
	check(far_sprite.texture.resource_path.ends_with("charizardmegax/front_shiny.png"), "mega evolution shows the mega sheet")
	check(far_sprite.sheet.hframes == 37 and far_sprite.region_rect == far_sprite.sheet.frame_rect(0), "mega sheet laid out")
	scene.presenter.enqueue(_events(["|-start|p1a: Pikachu|Dynamax|Gmax"]))
	await process_frame
	check(near_sprite.texture.resource_path.ends_with("pikachugmax/back.png"), "Gigantamax shows the -Gmax sheet")
	check(is_equal_approx(near.size_factor, scene.presenter.effects.dynamax_scale) and near_sprite.scale.is_equal_approx(near.full_scale()), "Dynamax grows the sprite")
	scene.presenter.enqueue(_events(["|-end|p1a: Pikachu|Dynamax"]))
	await process_frame
	check_eq(near_sprite.texture.resource_path.get_file(), "back_female.png", "after Dynamax the normal sheet is back")
	check(near_sprite.scale.is_equal_approx(near_size), "and its size again")
	scene.presenter.enqueue(_events(["|-damage|p2a: Charizard|0 fnt", "|faint|p2a: Charizard"]))
	await process_frame
	check(not far_sprite.playing and far_sprite.region_enabled, "fainting freezes the frame and crops it")
	check(not far_sprite.visible and far.is_empty(), "fainted Pokémon is gone")
	scene.presenter.enqueue(_events(["|switch|p2a: Blissey|Blissey, F|100/100"]))
	await process_frame
	check(not far_sprite.is_animated() and far_sprite.texture == scene.sprite_provider.placeholder_front, "species without a sheet shows the placeholder")
	check(scene.sprite_provider.placeholder_front.resource_path.ends_with("pokemon/unknown/front.png"), "the module's placeholder is B2W2's \"?\" Pokémon")
	check(far_sprite.self_modulate == Color.WHITE, "the \"?\" Pokémon is not tinted")
	check(far_sprite.visible and far_sprite.region_rect == Rect2(Vector2.ZERO, far_sprite.texture.get_size()) and far_sprite.modulate.a == 1.0, "a new Pokémon after a faint is fully shown")
	viewport.queue_free()
	await process_frame
	await process_frame
