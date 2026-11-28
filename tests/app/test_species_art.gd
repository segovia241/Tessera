extends TTest

const FIXTURES: String = "res://tests/fixtures/species_art"


func run() -> void:
	_test_overworld_states()
	_test_gif()
	_test_prepare()
	await _test_save()
	_test_variants()
	_test_index()


func _fixture(file: String) -> String:
	return ProjectSettings.globalize_path(FIXTURES.path_join(file))


func _test_gif() -> void:
	var gif: TGifDecoder = TGifDecoder.new()
	check(gif.decode_file(_fixture("anim.gif")), "gif: decodes (%s)" % gif.error)
	check_eq(gif.frames.size(), 3, "gif: three frames")
	check_eq(Vector2i(gif.width, gif.height), Vector2i(40, 32), "gif: canvas size")
	if gif.frames.size() == 3:
		check_eq([gif.frames[0].delay_cs, gif.frames[1].delay_cs, gif.frames[2].delay_cs], [10, 20, 30], "gif: delays in hundredths")
		check(gif.frames[0].image.get_pixel(8, 10).is_equal_approx(Color(1, 0, 0, 1)), "gif: first frame colour")
		check(gif.frames[0].image.get_pixel(30, 10).a == 0.0, "gif: transparency kept")
		check(gif.frames[1].image.get_pixel(8, 10).a == 0.0, "gif: disposal to background clears the last frame")
		check(gif.frames[2].image.get_pixel(24, 20).is_equal_approx(Color(0, 0, 1, 1)), "gif: third frame colour")
	var interlaced: TGifDecoder = TGifDecoder.new()
	check(interlaced.decode_file(_fixture("anim_interlaced.gif")) and interlaced.frames.size() == 3, "gif: interlaced decodes")
	if interlaced.frames.size() == 3:
		check(interlaced.frames[1].image.get_pixel(16, 27).is_equal_approx(Color(0, 200.0 / 255.0, 0, 1)), "gif: interlaced rows in place")
	check(not TGifDecoder.new().decode(PackedByteArray([1, 2, 3])), "gif: garbage is refused")


func _test_prepare() -> void:
	var gif: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.FRONT, _fixture("anim.gif"))
	check(gif.error.is_empty() and gif.frame_count == 3, "front gif: three frames (%s)" % gif.error)
	check_eq(gif.meta.get("frame_size"), [40, 32], "front gif: frame size in the timeline")
	check_eq(gif.meta.get("columns"), 3, "front gif: columns")
	var frames: Array = (gif.meta["sequences"] as Array)[0]["frames"]
	check_eq(frames, [[0, 6], [1, 12], [2, 18]], "front gif: delays become 60 Hz ticks")
	check_eq(gif.image.get_size(), Vector2i(120, 32), "front gif: sheet")
	var sheet: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.BACK, _fixture("sheet_3_of_4.png"), Vector2i(40, 32), 4)
	check_eq(sheet.frame_count, 3, "back sheet: empty trailing cell dropped")
	check_eq((sheet.meta["sequences"] as Array)[0]["frames"], [[0, 4], [1, 4], [2, 4]], "back sheet: the chosen ticks")
	var single: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.FRONT, _fixture("single.png"))
	check(single.error.is_empty() and single.frame_count == 1 and single.image.get_size() == Vector2i(64, 64), "single png: one still frame")
	var icon: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.ICON, _fixture("icon.png"))
	check(icon.error.is_empty() and icon.meta.is_empty() and icon.image.get_size() == Vector2i(64, 32), "icon: two frames, no timeline")
	var one_icon: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.ICON, _fixture("single.png"))
	check(one_icon.error.is_empty() and one_icon.image.get_size() == Vector2i(128, 64), "icon: a single square is doubled")
	var ow: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.OVERWORLD, _fixture("overworld_strip.png"))
	check(ow.error.is_empty() and ow.image.get_size() == Vector2i(96, 16) and ow.meta.is_empty(), "overworld: six-frame strip, no timeline")
	var bad_ow: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.OVERWORLD, _fixture("single.png"))
	check_eq(bad_ow.error, "APP_SPECIES_ART_ERROR_OVERWORLD", "overworld: a single frame is refused")
	check_eq(TSpeciesArt.prepare(TSpeciesArt.Slot.FRONT, _fixture("cry.wav")).error, "APP_SPECIES_ART_ERROR_FORMAT", "front: audio is refused")


func _test_save() -> void:
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/species_art/project")
	TProjectService.delete_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var art: TSpeciesArt = TSpeciesArt.new(dir, "Charizard-Mega-X")
	check_eq(art.id, "charizardmegax", "id: Showdown id of the form")
	check_eq(art.relative_path(TSpeciesArt.Slot.FRONT, true, true), "assets/bw2/pokemon/animated/charizardmegax/front_female_shiny.png", "path: front female shiny")
	check_eq(art.relative_path(TSpeciesArt.Slot.ICON, true, false), "assets/bw2/pokemon/icons/charizardmegax_shiny.png", "path: icon shiny")
	check_eq(art.relative_path(TSpeciesArt.Slot.OVERWORLD, false, true), "assets/pokemon/overworld/charizardmegax/female.png", "path: overworld female")
	var gif: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.FRONT, _fixture("anim.gif"))
	check_eq(art.save(TSpeciesArt.Slot.FRONT, false, false, gif), "", "save: front")
	var front: String = art.project_path(TSpeciesArt.Slot.FRONT, false, false)
	check(FileAccess.file_exists(front) and FileAccess.file_exists(art.meta_project_path(TSpeciesArt.Slot.FRONT)), "save: sheet and front.json written")
	var meta: Dictionary = TSpeciesSheets.read_meta(front)
	check_eq(int(meta.get("frame_count", 0)), 3, "save: the game's reader finds the timeline")
	var shown: Dictionary = art.current(TSpeciesArt.Slot.FRONT, false, false)
	check(shown["source"] == "project" and (shown["image"] as Image).get_size() == Vector2i(120, 32), "current: reads the project's file")
	var sheet: TSpeciesSheet = TSpeciesSheet.from_animated(ImageTexture.create_from_image(shown["image"] as Image), meta)
	check(sheet.animated and sheet.frames == 3 and sheet.frame_size == Vector2i(40, 32), "the game's sheet plays three frames")
	var other: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.FRONT, _fixture("single.png"))
	check(art.timeline_conflict(TSpeciesArt.Slot.FRONT, true, false, other), "conflict: a shiny with another layout would break the shared timeline")
	check(not art.timeline_conflict(TSpeciesArt.Slot.FRONT, true, false, gif), "conflict: the same layout is fine")
	check(not art.timeline_conflict(TSpeciesArt.Slot.FRONT, false, false, other), "conflict: replacing the only variant is fine")
	check_eq(art.save_cry(_fixture("cry.wav")), "", "cry: copied")
	check_eq(art.existing_cry(), art.cry_project_path("wav"), "cry: found")
	check(TSpeciesArt.load_audio(art.existing_cry()) != null, "cry: plays")
	art.remove_cry()
	check_eq(art.existing_cry(), "", "cry: removed")
	art.remove(TSpeciesArt.Slot.FRONT, false, false)
	check(not FileAccess.file_exists(front) and not FileAccess.file_exists(art.meta_project_path(TSpeciesArt.Slot.FRONT)), "remove: the last variant takes the timeline")
	check_eq(art.relative_path(TSpeciesArt.Slot.FOOTPRINT, true, true), "assets/bw2/pokemon/footprints/charizardmegax.png", "path: footprint has no variants")
	var print_art: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.FOOTPRINT, _fixture("single.png"))
	check(print_art.error.is_empty() and print_art.image.get_size() == Vector2i(64, 64) and print_art.meta.is_empty(), "footprint: one square image, no timeline")
	check_eq(TSpeciesArt.prepare(TSpeciesArt.Slot.FOOTPRINT, _fixture("icon.png")).error, "APP_SPECIES_ART_ERROR_FOOTPRINT", "footprint: a non-square image is refused")
	var shipped_print: Dictionary = TSpeciesArt.new(dir, "Pikachu").current(TSpeciesArt.Slot.FOOTPRINT, true, false)
	check(shipped_print["source"] == "default" and (shipped_print["image"] as Image).get_size() == Vector2i(16, 16), "footprint: Tessera ships B2W2's 16x16 prints (of its test species)")
	var dex: Dictionary = TSpeciesArt.new(dir, "Pikachu").dex_entry()
	check_eq(dex.get("source"), "default", "dex: Tessera's entry")
	check_eq((dex.get("category", {}) as Dictionary).get("es"), "Pokémon Ratón", "dex: official Spanish category")
	check(str((dex.get("text", {}) as Dictionary).get("en", "")).begins_with("It occasionally uses an electric shock"), "dex: official English entry")
	check(is_equal_approx(float(dex.get("height", 0)), 0.4) and is_equal_approx(float(dex.get("weight", 0)), 6.0), "dex: height and weight in m and kg")
	var mega: TSpeciesArt = TSpeciesArt.new(dir, "Charizard-Mega-X")
	mega.set_species("Charizard-Mega-X", "Charizard")
	check_eq(mega.dex_entry().get("source"), "inherited", "dex: a form without its own entry inherits the base species'")
	var edited: Dictionary = mega.dex_entry()
	(edited["category"] as Dictionary)["es"] = "Pokémon Llama Negra"
	check_eq(mega.save_dex_entry(edited), "", "dex: save")
	var after: Dictionary = mega.dex_entry()
	check(after.get("source") == "project" and (after["category"] as Dictionary)["es"] == "Pokémon Llama Negra", "dex: the form's own entry in the project")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(TSpeciesArt.DEX_FILE))) as Dictionary
	check(written.has("charizardmegax") and written.has("pikachu") and not (written["charizardmegax"] as Dictionary).has("source"), "dex: the project's entries.json keeps every species")
	var pikachu: TSpeciesArt = TSpeciesArt.new(dir, "Pikachu")
	check_eq(pikachu.current(TSpeciesArt.Slot.ICON, false, false)["source"], "default", "current: Tessera's icon when the project has none")
	check_eq(pikachu.current(TSpeciesArt.Slot.OVERWORLD, true, false)["source"], "default", "current: Tessera's overworld shiny")
	TProjectService.delete_dir(dir)
	await process_frame


func _test_variants() -> void:
	check_eq(TSpeciesSheets.variant_order(false, false), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 1)], "variants: male normal, then female, then the shinies")
	check_eq(TSpeciesSheets.variant_order(true, true), [Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, 0)], "variants: female shiny, then male shiny, then female, then normal")
	check_eq(TSpeciesSheets.variant_suffix(Vector2i(1, 1)), "_female_shiny", "variants: file suffix")
	check_eq(TBw2Followers.variant_file(Vector2i(1, 0)), "shiny.png", "variants: overworld file")
	var dir: String = OS.get_environment("HOME").path_join(".cache/tessera_tests/species_art/variants")
	TProjectService.delete_dir(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var art: TSpeciesArt = TSpeciesArt.new(dir, "Pikachu-Original")
	var female_only: TSpeciesArt.Prepared = TSpeciesArt.prepare(TSpeciesArt.Slot.FRONT, _fixture("single.png"))
	art.save(TSpeciesArt.Slot.FRONT, false, true, female_only)
	var asked_male: Dictionary = art.current(TSpeciesArt.Slot.FRONT, false, false)
	check(asked_male["source"] == "project" and str(asked_male["path"]).ends_with("front_female.png") and not asked_male["exact"], "a species drawn only as female shows it for male too")
	art.save(TSpeciesArt.Slot.ICON, true, false, TSpeciesArt.prepare(TSpeciesArt.Slot.ICON, _fixture("icon.png")))
	var asked_normal: Dictionary = art.current(TSpeciesArt.Slot.ICON, false, false)
	check(str(asked_normal["path"]).ends_with("pikachuoriginal_shiny.png"), "an icon only in shiny is used for the normal one")
	TProjectService.delete_dir(dir)


func _test_index() -> void:
	var index: Array = TSpeciesArt.species_index()
	check(index.size() >= 1000, "index: every species (%d)" % index.size())
	var found: Dictionary = {}
	for entry: Variant in index:
		if (entry as Dictionary).get("name") == "Charizard":
			found = entry as Dictionary
	var names: Array = []
	for form: Variant in found.get("forms", []):
		names.append((form as Dictionary)["name"])
	check_eq(names, ["Charizard", "Charizard-Mega-X", "Charizard-Mega-Y", "Charizard-Gmax"], "index: Charizard's forms")


func _test_overworld_states() -> void:
	var art: TSpeciesArt = TSpeciesArt.new(OS.get_environment("HOME").path_join(".cache/tessera_tests/none"), "Magikarp")
	check(art.relative_path(TSpeciesArt.Slot.OVERWORLD_SURF, true, false).ends_with("magikarp/surf_shiny.png"), "states: the surfing sheet's path")
	check(art.relative_path(TSpeciesArt.Slot.OVERWORLD_FLY, false, true).ends_with("magikarp/fly_female.png"), "states: the flying sheet's path")
	check_eq(TSpeciesArt.overworld_name(TSpeciesArt.Slot.OVERWORLD_SURF, false, false), TBw2OverworldArt.file_name(TBw2OverworldArt.State.SURF, Vector2i.ZERO), "states: the same names the game reads")
	var essentials: Image = Image.create_empty(256, 256, false, Image.FORMAT_RGBA8)
	for row: int in 4:
		essentials.fill_rect(Rect2i(0, row * 64, 64, 64), Color(row / 4.0, 0, 0, 1))
	var sheet: Image = TSpeciesArt.overworld_sheet(essentials)
	check(sheet != null and sheet.get_size() == Vector2i(96, 128), "states: an Essentials sheet becomes a 3x4 sheet at the DS size (%s)" % str(sheet.get_size() if sheet else Vector2i.ZERO))
	if sheet != null:
		check(sheet.get_pixel(0, 32 + 1).r > 0.7 and sheet.get_pixel(0, 64 + 1).r > 0.2 and sheet.get_pixel(0, 64 + 1).r < 0.3, "states: its rows down, up, left, right")
	var parsed: TSpeciesBulk.Item = TSpeciesBulk.parse("surf_shiny.png")
	check(parsed.error.is_empty() and parsed.slot == TSpeciesArt.Slot.OVERWORLD_SURF and parsed.shiny, "bulk: surf_shiny.png is the shiny surfing sheet")
	check_eq(TSpeciesBulk.parse("fly.png").slot, TSpeciesArt.Slot.OVERWORLD_FLY, "bulk: fly.png the flying one")
