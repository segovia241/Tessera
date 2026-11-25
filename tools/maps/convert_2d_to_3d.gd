extends SceneTree


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("usage: -- <2D map scene> <rules json> <3D tile library> <output 3D scene>")
		quit(1)
		return
	var source: TesseraMap = (load(args[0]) as PackedScene).instantiate() as TesseraMap
	root.add_child(source)
	var converter: TMapConverter3D = TMapConverter3D.new(load(args[2]) as MeshLibrary, TTileRules3D.load_json(args[1]))
	var map: TesseraMap3D = converter.convert(source)
	map.name = args[3].get_file().get_basename().to_pascal_case()
	var packed: PackedScene = PackedScene.new()
	packed.pack(map)
	DirAccess.make_dir_recursive_absolute(args[3].get_base_dir())
	print("saved ", args[3], " (", error_string(ResourceSaver.save(packed, args[3])), "), cells that differ from 2D: ", converter.mismatches.size())
	map.free()
	source.free()
	quit(0 if converter.mismatches.is_empty() else 1)
