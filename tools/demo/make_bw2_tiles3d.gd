extends SceneTree

const TILESET: String = "tilesets/bw2_tiles3d.json"
const OUT_LIB: String = "bw2_tiles3d.res"
const OUT_COLLISION: String = "collision_3d.tres"


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var root: String = args[0] if args.size() > 0 else "res://"
	var out_dir: String = args[1] if args.size() > 1 else "res://tilesets"
	var tileset: TTileset3D = TTileset3D.load_json(root.path_join(TILESET), root)
	if tileset == null:
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var lib: MeshLibrary = TTileLibrary3D.build(tileset)
	ResourceSaver.save(lib, out_dir.path_join(OUT_LIB))
	print("saved ", out_dir.path_join(OUT_LIB), " with ", lib.get_item_list().size(), " items")
	ResourceSaver.save(TTileLibrary3D.collision_library(), out_dir.path_join(OUT_COLLISION))
	print("saved ", out_dir.path_join(OUT_COLLISION))
	quit()
