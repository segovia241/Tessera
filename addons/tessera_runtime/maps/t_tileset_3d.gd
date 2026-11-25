class_name TTileset3D
extends Resource
## A 3D tileset as data: a folder of PNG textures, a folder of models and the list of tiles made from
## them. TTileLibrary3D turns it into the MeshLibrary a GridMap paints with, one item per tile piece.
## It is usually written as a JSON file next to the textures, so it can be edited without the engine.
##
## `folder` and `models` may be relative: they are then read from `root`, the folder of the project the
## tileset is used in (res:// by default), so the same tileset serves a game project and any folder
## that holds a copy of its assets.
##
## Ground tiles (`ground`): `key`, `name` (with its tags in brackets), `top` (PNG that repeats over the
## world), and optionally `group` (tiles of one group join without an edge), `wall` and `lip` (the side
## and its strip, when not the tileset's), `border` (an atlas of 47 edge pieces), `steps` (a lower
## neighbor gets a sloped bank instead of a box), `layers` ([png, height, frames, fps] planes above the
## top), `frames` and `fps` (the top is a strip of frames), `solid` (blocks), `sunk` (units the top lies
## below the cell, for water) and `pond` ({`shore` png, `radius`, `reflection`}: drawn by TPondWater3D).
## Ramps (`ramps`): `key`, `name`, `top`, `wall` and `world` (the top repeats over the world).
## Objects (`objects`): `key`, `name`, `form` (cross, plane, block or model) and `sprite`, `top`,
## `height`, `walkable`, or `model`, `size`, `shift` and `box` for models. Lengths are in sixteenths of
## a cell.

const FORMS: Array[String] = ["cross", "plane", "block", "model"]

@export var root: String = "res://"
@export var folder: String = ""
@export var models: String = ""
@export var wall: String = ""
@export var lip: String = ""
@export var low_wall: String = ""
@export var ground: Array[Dictionary] = []
@export var ramps: Array[Dictionary] = []
@export var objects: Array[Dictionary] = []

var _textures: Dictionary[String, Texture2D] = {}


static func load_json(path: String, p_root: String = "res://") -> TTileset3D:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		push_error("TTileset3D: %s is not a tileset" % path)
		return null
	var ts: TTileset3D = from_dictionary(data)
	ts.root = p_root
	return ts


static func from_dictionary(data: Dictionary) -> TTileset3D:
	var ts: TTileset3D = TTileset3D.new()
	ts.folder = String(data.get("folder", ""))
	ts.models = String(data.get("models", ""))
	ts.wall = String(data.get("wall", ""))
	ts.lip = String(data.get("lip", ""))
	ts.low_wall = String(data.get("low_wall", ""))
	ts.ground.assign(data.get("ground", []))
	ts.ramps.assign(data.get("ramps", []))
	ts.objects.assign(data.get("objects", []))
	return ts


func to_dictionary() -> Dictionary:
	return {"folder": folder, "models": models, "wall": wall, "lip": lip, "low_wall": low_wall,
		"ground": ground, "ramps": ramps, "objects": objects}


func save_json(path: String) -> Error:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(to_dictionary(), "\t"))
	return OK


func find(key: String) -> Dictionary:
	for list: Array[Dictionary] in [ground, ramps, objects]:
		for def: Dictionary in list:
			if def.get("key", "") == key:
				return def
	return {}


func texture(png: String) -> Texture2D:
	if _textures.has(png):
		return _textures[png]
	var path: String = resolve(folder).path_join(png)
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	elif FileAccess.file_exists(path):
		var img: Image = Image.load_from_file(path)
		if img != null:
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		push_error("TTileset3D: missing texture %s" % path)
	_textures[png] = tex
	return tex


func model_path(model: String) -> String:
	return resolve(models).path_join(model)


func resolve(path: String) -> String:
	if path.is_empty() or path.contains("://") or path.is_absolute_path():
		return path
	return root.path_join(path)


func wall_of(def: Dictionary) -> String:
	return String(def.get("wall", wall))


func lip_of(def: Dictionary) -> String:
	return String(def.get("lip", lip))
