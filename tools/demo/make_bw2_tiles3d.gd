extends SceneTree

const TILESET: String = "res://tilesets/bw2_tiles3d.json"
const OUT_LIB: String = "res://tilesets/bw2_tiles3d.res"
const OUT_COLLISION: String = "res://tilesets/collision_3d.tres"


func _init() -> void:
	var tileset: TTileset3D = TTileset3D.load_json(TILESET)
	if tileset == null:
		quit(1)
		return
	var lib: MeshLibrary = TTileLibrary3D.build(tileset)
	ResourceSaver.save(lib, OUT_LIB)
	print("saved ", OUT_LIB, " with ", lib.get_item_list().size(), " items")
	ResourceSaver.save(TTileLibrary3D.collision_library(), OUT_COLLISION)
	print("saved ", OUT_COLLISION)
	quit()
