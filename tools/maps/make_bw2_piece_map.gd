extends SceneTree
## Makes the GridMap version of a Black 2 / White 2 model map from the pieces
## tools/maps/slice_bw2_map_pieces.py cut: a MeshLibrary with every piece and every prop of the zone
## (`tilesets/bw2_pieces_<zone>.res`) and the map painted with it (`maps/<zone>_pieces.tscn`), which is
## the zone's model map (`maps/<zone>.tscn`: same terrain, player, warps) with its models replaced by
## two GridMaps.
##
## Run it in a game project made from the Pokémon template, where the models are at
## `res://assets/bw2/campo`, and copy the two files back into `templates/pokebw2`:
##     godot --headless --path <game> -s <repo>/tools/maps/make_bw2_piece_map.gd -- <pieces.json>

const MODELS: String = "res://assets/bw2/campo"
const UNIT: float = 16.0

var _data: Dictionary = {}
var _lib: MeshLibrary = MeshLibrary.new()
var _piece_items: PackedInt32Array = PackedInt32Array()
var _prop_items: Dictionary[String, int] = {}
var _bases: Dictionary[String, Dictionary] = {}
var _wraps: Dictionary[String, Dictionary] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0])) if args.size() == 1 else null
	if not data is Dictionary:
		push_error("usage: -- <pieces.json>")
		quit(1)
		return
	_data = data
	var zone: String = _data.zone
	var library_path: String = "res://tilesets/bw2_pieces_%s.res" % zone
	_build_library()
	ResourceSaver.save(_lib, library_path)
	_lib = load(library_path) as MeshLibrary
	var map: TesseraMap3D = (load("res://maps/%s.tscn" % zone) as PackedScene).instantiate() as TesseraMap3D
	map.name = zone.to_pascal_case() + "Pieces"
	map.ds_materials = false
	var models: Node3D = map.find_models()
	for child: Node in models.get_children():
		models.remove_child(child)
		child.free()
	models.transform = Transform3D.IDENTITY
	var terrain: GridMap = _grid_map("Terrain", models, map)
	var placed: int = 0
	for entry: Array in _data.placed:
		if int(entry[3]) >= 0:
			terrain.set_cell_item(Vector3i(int(entry[0]), int(entry[1]), int(entry[2])), _piece_items[int(entry[3])])
			placed += 1
	var props: GridMap = _grid_map("Props", models, map)
	for prop: Dictionary in _data.props:
		var at: Vector3i = Vector3i(int(prop.cell[0]), roundi(prop.height), int(prop.cell[1]))
		while props.get_cell_item(at) != GridMap.INVALID_CELL_ITEM:
			at.y -= 1
		var turn: Basis = Basis(Vector3.UP, int(prop.turn) * PI / 2.0)
		props.set_cell_item(at, _prop_items[_prop_key(prop, roundi(prop.height) - at.y)], props.get_orthogonal_index_from_basis(turn))
	var packed: PackedScene = PackedScene.new()
	packed.pack(map)
	map.free()
	var path: String = "res://maps/%s_pieces.tscn" % zone
	ResourceSaver.save(packed, path)
	print("saved %s and %s: %d pieces (%d placed), %d prop items for %d props, %d materials" % [path, library_path, _piece_items.size(),
		placed, _prop_items.size(), _data.props.size(), _materials.size()])
	quit()


func _grid_map(p_name: String, parent: Node3D, owner: Node) -> GridMap:
	var made: GridMap = GridMap.new()
	made.name = p_name
	made.mesh_library = _lib
	made.cell_size = Vector3.ONE
	made.cell_center_y = false
	parent.add_child(made)
	made.owner = owner
	return made


func _prop_key(prop: Dictionary, lift: int) -> String:
	return "%s %d %d %d %d" % [prop.name, int(prop.offset[0]), int(prop.offset[1]), int(prop.turn), lift]


func _build_library() -> void:
	var counts: Dictionary[String, int] = {"ground": 0, "above": 0}
	for piece: Dictionary in _data.pieces:
		var id: int = _lib.get_last_unused_item_id()
		counts[piece.layer] += 1
		var item_name: String = "%s %04d" % ["Ground" if piece.layer == "ground" else "Piece", counts[piece.layer]]
		if not (piece.tags as Array).is_empty():
			item_name += " [%s]" % " ".join(PackedStringArray(piece.tags))
		_lib.create_item(id)
		_lib.set_item_name(id, item_name)
		_lib.set_item_mesh(id, _piece_mesh(piece))
		_piece_items.append(id)
	var taken: Dictionary[Vector3i, bool] = {}
	for prop: Dictionary in _data.props:
		var at: Vector3i = Vector3i(int(prop.cell[0]), roundi(prop.height), int(prop.cell[1]))
		while taken.has(at):
			at.y -= 1
		taken[at] = true
		var lift: int = roundi(prop.height) - at.y
		var key: String = _prop_key(prop, lift)
		if _prop_items.has(key):
			continue
		var id: int = _lib.get_last_unused_item_id()
		var turn: Basis = Basis(Vector3.UP, int(prop.turn) * PI / 2.0)
		var shift: Vector3 = turn.inverse() * Vector3(float(prop.offset[0]) / UNIT, 0.0, float(prop.offset[1]) / UNIT) + Vector3(0.0, lift, 0.0)
		_lib.create_item(id)
		_lib.set_item_name(id, "%s (B2W2)" % String(prop.name).capitalize())
		_lib.set_item_mesh(id, _prop_mesh(MODELS.path_join("props").path_join(String(prop.model)), shift))
		_prop_items[key] = id


func _piece_mesh(piece: Dictionary) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for surface: Dictionary in piece.surfaces:
		var v: Array = surface.vertices
		var t: Array = surface.uvs
		var vertices: PackedVector3Array = PackedVector3Array()
		var uvs: PackedVector2Array = PackedVector2Array()
		@warning_ignore("integer_division")
		for corner: int in v.size() / 3:
			var at: int = corner - corner % 3 + [0, 2, 1][corner % 3]
			vertices.append(Vector3(v[at * 3], v[at * 3 + 1], v[at * 3 + 2]))
			uvs.append(Vector2(t[at * 2], t[at * 2 + 1]))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _material(MODELS.path_join(String(surface.model)), String(surface.material)))
	return mesh


func _prop_mesh(path: String, shift: Vector3) -> ArrayMesh:
	_read_materials(path)
	var mesh: ArrayMesh = ArrayMesh.new()
	var scene: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		var place: Transform3D = Transform3D(Basis(), shift) * Transform3D(Basis().scaled(Vector3.ONE / UNIT), Vector3.ZERO) * _transform_in(instance, scene)
		for surface: int in instance.mesh.get_surface_count():
			var arrays: Array = instance.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in vertices.size():
				vertices[i] = place * vertices[i]
			var kept: Array = []
			kept.resize(Mesh.ARRAY_MAX)
			kept[Mesh.ARRAY_VERTEX] = vertices
			kept[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_TEX_UV]
			kept[Mesh.ARRAY_COLOR] = arrays[Mesh.ARRAY_COLOR]
			kept[Mesh.ARRAY_INDEX] = arrays[Mesh.ARRAY_INDEX]
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kept)
			var base: BaseMaterial3D = instance.mesh.surface_get_material(surface) as BaseMaterial3D
			mesh.surface_set_material(mesh.get_surface_count() - 1, _material(path, base.resource_name))
	scene.free()
	return mesh


func _transform_in(node: Node3D, top: Node3D) -> Transform3D:
	var total: Transform3D = Transform3D.IDENTITY
	var at: Node3D = node
	while at != null and at != top:
		total = at.transform * total
		at = at.get_parent() as Node3D
	return top.transform * total


func _read_materials(path: String) -> void:
	if _bases.has(path):
		return
	var found: Dictionary = {}
	var scene: Node = (load(path) as PackedScene).instantiate()
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node as MeshInstance3D
		for surface: int in instance.mesh.get_surface_count():
			var base: BaseMaterial3D = instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if base != null:
				found[base.resource_name] = base
	scene.free()
	_bases[path] = found
	_wraps[path] = TModelMaterial3D.glb_wraps(path)


func _material(path: String, material: String) -> ShaderMaterial:
	_read_materials(path)
	var source: BaseMaterial3D = _bases[path].get(material) as BaseMaterial3D
	if source == null:
		push_error("no material %s in %s" % [material, path])
		return null
	var made: ShaderMaterial = TModelMaterial3D.from(source, _wraps[path])
	var texture: Texture2D = source.albedo_texture
	var key: String = "%s|%s|%s|%s|%s" % [made.shader.resource_path, texture.resource_path if texture != null else material,
		made.get_shader_parameter("wrap"), made.get_shader_parameter("cutoff"), made.get_shader_parameter("color")]
	if not _materials.has(key):
		_materials[key] = made
	return _materials[key]
