extends TTest

var work: String = ""


func run() -> void:
	work = OS.get_environment("HOME").path_join(".cache/tessera_tests/tile_animation")
	TProjectService.delete_dir(work)
	DirAccess.make_dir_recursive_absolute(work)
	_test_read_existing()
	_test_add()
	TProjectService.delete_dir(work)


func _sheet(file: String, frame: Vector2i, frames: int) -> String:
	var image: Image = Image.create_empty(frame.x * frames, frame.y, false, Image.FORMAT_RGBA8)
	for i: int in frames:
		image.fill_rect(Rect2i(i * frame.x, 0, frame.x, frame.y), Color.from_hsv(float(i) / frames, 0.8, 0.9))
	var path: String = work.path_join(file)
	image.save_png(path)
	return path


func _test_read_existing() -> void:
	TEditorTileSet.forget()
	var tile_set: TEditorTileSet = TEditorTileSet.load_from(ProjectSettings.globalize_path("res://templates/pokebw2"), "res://tilesets/emerald_general_petalburg.tres")
	check(tile_set.has_animations(), "read: Emerald's water is animated")
	var source: TEditorTileSet.Source = tile_set.sources[2]
	var animation: Dictionary = source.animations.get(Vector2i(0, 6), {})
	check((animation.get("durations", PackedFloat32Array()) as PackedFloat32Array).size() == 4, "read: four frames")
	check_eq(source.region_at(Vector2i(0, 6), 0.0), source.region(Vector2i(0, 6)), "play: frame 0 at the start")
	check_eq(source.region_at(Vector2i(0, 6), 0.3), source.region(Vector2i(1, 6)), "play: frame 1 after 0.27 s")
	check_eq(source.region_at(Vector2i(0, 6), 1.1), source.region(Vector2i(0, 6)), "play: it loops")


func _test_add() -> void:
	var root: String = ProjectSettings.globalize_path("res://")
	var copy: String = "res://tests/fixtures/pokebw2_maps/tilesets/zz_anim_check.tres"
	DirAccess.copy_absolute(root.path_join("tests/fixtures/pokebw2_maps/tilesets/emerald_general_petalburg.tres"), ProjectSettings.globalize_path(copy))
	TEditorTileSet.forget()
	var tile_set: TEditorTileSet = TEditorTileSet.load_from(root, copy)
	var before: int = tile_set.sources.size()
	var guess: Array = TEditorTileSet.guess_frames(Image.load_from_file(_sheet("lava.png", Vector2i(16, 16), 3)))
	check(guess[0] == Vector2i(16, 16) and guess[1] == 3, "guess: square frames as tall as the sheet")
	var id: int = tile_set.add_animated(root, work.path_join("lava.png"), Vector2i(16, 16), 3, 0.2)
	check(id == before and tile_set.sources.has(id), "add: a new source (%s)" % tile_set.last_error)
	var big: int = tile_set.add_animated(root, _sheet("falls.png", Vector2i(32, 32), 2), Vector2i(32, 32), 2, 0.25)
	check(big == before + 1, "add: a 2x2 block")
	check_eq(tile_set.add_animated(root, work.path_join("lava.png"), Vector2i(20, 16), 2, 0.2), -1, "add: a frame size that is not tiles is refused")
	check(FileAccess.file_exists(root.path_join("assets/tiles/animated/lava.png")) or FileAccess.file_exists(ProjectSettings.globalize_path(TEditorTileSet.ANIMATED_DIR).path_join("lava.png")), "add: the sheet is copied into the project")
	TEditorTileSet.forget()
	var reread: TEditorTileSet = TEditorTileSet.load_from(root, copy)
	check(reread.sources.has(id) and reread.sources[id].animations.has(Vector2i(0, 0)), "add: the editor reads it back")
	check_eq(reread.sources[big].region_at(Vector2i(1, 1), 0.3), reread.sources[big].region(Vector2i(3, 1)), "add: a block's frames are a block apart")
	var imported_copy: String = "res://tests/fixtures/pokebw2_maps/tilesets/zz_anim_check_imported.tres"
	var text: String = FileAccess.get_file_as_string(ProjectSettings.globalize_path(copy))
	var stand_in: String = "res://templates/pokebw2/assets/emerald/tilesets/general_petalburg/bottom.png"
	for sheet: String in ["lava", "falls"]:
		text = text.replace("%s/%s.png" % [TEditorTileSet.ANIMATED_DIR, sheet], stand_in)
	var out: FileAccess = FileAccess.open(ProjectSettings.globalize_path(imported_copy), FileAccess.WRITE)
	out.store_string(text)
	out.close()
	var loaded: TileSet = ResourceLoader.load(imported_copy, "TileSet", ResourceLoader.CACHE_MODE_IGNORE) as TileSet
	DirAccess.remove_absolute(ProjectSettings.globalize_path(imported_copy))
	check(loaded != null and loaded.has_source(id) and loaded.has_source(big), "godot: the tile set loads with both new sources")
	if loaded != null and loaded.has_source(big):
		var atlas: TileSetAtlasSource = loaded.get_source(big) as TileSetAtlasSource
		check(atlas.get_tile_animation_frames_count(Vector2i(1, 0)) == 2 and atlas.get_tile_animation_separation(Vector2i(1, 0)) == Vector2i(1, 0), "godot: the block's tiles play two frames a block apart")
		check(is_equal_approx(atlas.get_tile_animation_frame_duration(Vector2i(0, 0), 1), 0.25), "godot: the frame duration")
	for file: String in DirAccess.get_files_at(ProjectSettings.globalize_path(TEditorTileSet.ANIMATED_DIR)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEditorTileSet.ANIMATED_DIR).path_join(file))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEditorTileSet.ANIMATED_DIR))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://assets/tiles"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://assets"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(copy))
