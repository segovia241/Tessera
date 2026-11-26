extends SceneTree

const USAGE: String = "usage: godot --headless --path <project> -s tools/maps/make_data_tiles.gd -- <out.tres> [tile size] [--no-modules] [--png <prefix>]"


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var positional: PackedStringArray = PackedStringArray()
	var png_prefix: String = ""
	var with_modules: bool = true
	var i: int = 0
	while i < args.size():
		var a: String = args[i]
		if a == "--no-modules":
			with_modules = false
		elif a == "--png" and i + 1 < args.size():
			i += 1
			png_prefix = args[i]
		else:
			positional.append(a)
		i += 1
	if positional.is_empty():
		push_error(USAGE)
		quit(1)
		return
	var out: String = positional[0]
	var tile_size: int = positional[1].to_int() if positional.size() > 1 else 16
	if with_modules:
		TGameBoot.ensure()
	var ids: PackedInt32Array = TDataTiles.behavior_ids()
	var tiles: TileSet = TDataTiles.build(tile_size, ids)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out).get_base_dir())
	var err: Error = ResourceSaver.save(tiles, out)
	if err != OK:
		push_error("could not save %s: %s" % [out, error_string(err)])
		quit(1)
		return
	if png_prefix != "":
		TDataTiles.collision_image(tile_size).save_png(png_prefix + "_collision.png")
		TDataTiles.behavior_image(tile_size, ids).save_png(png_prefix + "_behaviors.png")
	print("data tile set: %d behaviors, %d px tiles -> %s" % [ids.size(), tile_size, out])
	quit(0)
