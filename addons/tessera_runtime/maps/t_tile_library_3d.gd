class_name TTileLibrary3D
extends RefCounted
## Turns a TTileset3D into the MeshLibrary a GridMap paints with. Each tile becomes one item, or one
## item per piece when it has edges: 47 border pieces, and 46 step pieces for the tiles with `steps`.
## Blocking tiles get a box shape, which is what TesseraMap3D reads as an obstacle.
##
## The library remembers what it holds in its metadata, so maps and tools can find the pieces by key:
## ITEMS (key -> item), AUTOTILE and STEPS (key -> the item of each TAutotile47 piece), GROUPS
## (key -> group: tiles of one group join without an edge) and POND (the pond water settings).

const ITEMS: StringName = &"tessera_items"
const AUTOTILE: StringName = &"tessera_autotile"
const STEPS: StringName = &"tessera_steps"
const GROUPS: StringName = &"tessera_groups"
const POND: StringName = &"tessera_pond"
const WALL_KEY: String = "wall"
const SIDES: Array[Array] = [[TAutotile47.N, "N"], [TAutotile47.E, "E"], [TAutotile47.S, "S"], [TAutotile47.W, "W"]]
const CORNERS: Array[Array] = [[TAutotile47.NE, TAutotile47.N, TAutotile47.E, "NE"], [TAutotile47.SE, TAutotile47.S, TAutotile47.E, "SE"],
	[TAutotile47.SW, TAutotile47.S, TAutotile47.W, "SW"], [TAutotile47.NW, TAutotile47.N, TAutotile47.W, "NW"]]

var library: MeshLibrary = MeshLibrary.new()

var _tileset: TTileset3D
var _mesh: TTileMesh3D
var _masks: PackedInt32Array = TAutotile47.masks()
var _items: Dictionary = {}
var _autotile: Dictionary = {}
var _steps: Dictionary = {}
var _groups: Dictionary = {}
var _model_materials: Dictionary[BaseMaterial3D, ShaderMaterial] = {}


static func build(tileset: TTileset3D) -> MeshLibrary:
	var builder: TTileLibrary3D = TTileLibrary3D.new(tileset)
	return builder.library


static func collision_library() -> MeshLibrary:
	var lib: MeshLibrary = MeshLibrary.new()
	for entry: Array in [["Blocked", Color(1.0, 0.2, 0.2, 0.45)], ["Free [free]", Color(0.2, 1.0, 0.4, 0.45)]]:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = entry[1]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.9, 0.9, 0.9)
		var st: SurfaceTool = SurfaceTool.new()
		st.append_from(box, 0, Transform3D(Basis(), Vector3(0.0, 0.45, 0.0)))
		st.set_material(mat)
		var id: int = lib.get_last_unused_item_id()
		lib.create_item(id)
		lib.set_item_name(id, entry[0])
		lib.set_item_mesh(id, st.commit())
	return lib


func _init(tileset: TTileset3D) -> void:
	_tileset = tileset
	_mesh = TTileMesh3D.new(tileset)
	for def: Dictionary in tileset.ground:
		_add_ground(def)
	for def: Dictionary in tileset.ground:
		if def.get("steps", false):
			_add_steps(def)
	if not tileset.wall.is_empty():
		_add(WALL_KEY, "Cliff wall", _mesh.wall())
	for def: Dictionary in tileset.ramps:
		_add(def.key, def.name, _mesh.ramp(def))
	for def: Dictionary in tileset.objects:
		if def.form == "model":
			_add_model(def)
		else:
			var h: float = maxf(_mesh.object_height(def), 0.5)
			_add(def.key, def.name, _mesh.sprite_object(def),
				[] if def.get("walkable", false) else _box(Vector3(0.9, h, 0.9), Vector3(0, h / 2, 0)))
	library.set_meta(ITEMS, _items)
	library.set_meta(AUTOTILE, _autotile)
	library.set_meta(STEPS, _steps)
	library.set_meta(GROUPS, _groups)


func _add_ground(def: Dictionary) -> void:
	var shapes: Array = _box(Vector3.ONE, Vector3(0.0, 0.5, 0.0)) if def.get("solid", false) else []
	_groups[def.key] = def.get("group", def.key)
	if def.has("pond"):
		var pond: Dictionary = def.pond
		library.set_meta(POND, {"ground": _tileset.texture(pond.shore) if pond.has("shore") else null,
			"radius": float(pond.get("radius", TPondWater3D.RADIUS)), "reflection": float(pond.get("reflection", 0.0))})
	if not def.has("border"):
		_add(def.key, def.name, _mesh.ground(def), shapes)
		return
	var ids: PackedInt32Array = PackedInt32Array()
	for piece: int in _masks.size():
		var mask: int = _masks[piece]
		var whole: bool = mask == TAutotile47.FULL
		_add("%s/%d" % [def.key, mask], def.name if whole else _piece_name(def.name, "edge", mask),
			_mesh.ground(def, -1 if whole else piece), shapes)
		ids.append(_items["%s/%d" % [def.key, mask]])
	_autotile[def.key] = ids
	_items[def.key] = _items["%s/%d" % [def.key, TAutotile47.FULL]]


func _add_steps(def: Dictionary) -> void:
	var ids: PackedInt32Array = PackedInt32Array()
	for mask: int in _masks:
		if mask == TAutotile47.FULL:
			ids.append(_items[def.key])
			continue
		var key: String = "%s_step/%d" % [def.key, mask]
		_add(key, _piece_name(def.name, "step", mask), _mesh.step(def, mask))
		ids.append(_items[key])
	_steps[def.key] = ids


func _add_model(def: Dictionary) -> void:
	var path: String = _tileset.model_path(def.model)
	var scene: Node = (load(path) as PackedScene).instantiate()
	var shift: Array = def.get("shift", [0, 0, 0])
	var align: float = 0.5 if int(def.get("size", 1)) == 2 else 0.0
	var offset: Vector3 = Vector3(shift[0] / TTileMesh3D.UNIT + align, shift[1] / TTileMesh3D.UNIT, shift[2] / TTileMesh3D.UNIT + align)
	var place: Transform3D = Transform3D(Basis().scaled(Vector3.ONE / TTileMesh3D.UNIT), offset)
	var wraps: Dictionary = TModelMaterial3D.glb_wraps(path)
	var mesh: ArrayMesh = ArrayMesh.new()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		var xf: Transform3D = place * _transform_to(mi, scene)
		for s: int in mi.mesh.get_surface_count():
			var st: SurfaceTool = SurfaceTool.new()
			st.append_from(mi.mesh, s, xf)
			var src: Material = mi.get_active_material(s)
			if src is BaseMaterial3D:
				var base: BaseMaterial3D = src
				if not _model_materials.has(base):
					_model_materials[base] = TModelMaterial3D.from(base, wraps)
				src = _model_materials[base]
			st.set_material(src)
			st.commit(mesh)
	scene.free()
	var bounds: AABB = mesh.get_aabb()
	var size: Vector3 = (bounds.size - Vector3(0.5, 0.0, 0.5)).max(Vector3(0.5, 0.5, 0.5))
	var center: Vector3 = bounds.get_center()
	if def.has("box"):
		var r: Array = def.box
		size = Vector3((r[2] - r[0]) / TTileMesh3D.UNIT, bounds.size.y, (r[3] - r[1]) / TTileMesh3D.UNIT)
		center = Vector3(offset.x + (r[0] + r[2]) / 2.0 / TTileMesh3D.UNIT, center.y, offset.z + (r[1] + r[3]) / 2.0 / TTileMesh3D.UNIT)
	_add(def.key, def.name, mesh, [] if def.get("walkable", false) else _box(size, center))


func _transform_to(node: Node, top: Node) -> Transform3D:
	var xf: Transform3D = Transform3D()
	var n: Node = node
	while n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		if n == top:
			break
		n = n.get_parent()
	return xf


func _piece_name(tile_name: String, kind: String, mask: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for side: Array in SIDES:
		if mask & side[0] == 0:
			parts.append(side[1])
	for corner: Array in CORNERS:
		if mask & corner[1] != 0 and mask & corner[2] != 0 and mask & corner[0] == 0:
			parts.append("in " + corner[3])
	var label: String = "%s %s %s" % [tile_name.get_slice(" [", 0), kind, " ".join(parts)]
	return label + " [" + tile_name.get_slice("[", 1) if tile_name.contains("[") else label


func _box(size: Vector3, center: Vector3) -> Array:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	return [shape, Transform3D(Basis(), center)]


func _add(key: String, item_name: String, mesh: Mesh, shapes: Array = []) -> void:
	var id: int = library.get_last_unused_item_id()
	library.create_item(id)
	library.set_item_name(id, item_name)
	library.set_item_mesh(id, mesh)
	library.set_item_shapes(id, shapes)
	_items[key] = id
