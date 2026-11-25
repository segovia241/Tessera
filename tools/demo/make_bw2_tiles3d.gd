extends SceneTree

const TILES := "res://assets/bw2/tiles3d/"
const PROPS := "res://assets/bw2/campo/props/"
const SHADER := "res://addons/tessera_runtime/maps/t_tile_3d.gdshader"
const OUT_LIB := "res://tilesets/bw2_tiles3d.res"
const OUT_MAP := "res://maps/bw2_tiles_lab.tscn"
const PX := 16.0
const MAP_UV := 0
const MAP_TOP := 1
const MAP_SIDE := 2
const N := 1
const NE := 2
const E := 4
const SE := 8
const S := 16
const SW := 32
const W := 64
const NW := 128
const NEIGHBORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]

const GROUND := [
	{"key": "grass", "name": "Grass", "top": "hierba.png", "group": "green"},
	{"key": "tall_grass", "name": "Tall grass [tall_grass]", "top": "hierba.png", "group": "green",
		"layers": [["hierba_alta_capa0.png", 3.0, 1, 0.0], ["hierba_alta_capa1.png", 6.0, 1, 0.0]]},
	{"key": "flowers", "name": "Flowers", "top": "hierba.png", "group": "green",
		"layers": [["flores_capa0.png", 0.25, 4, 4.0]]},
	{"key": "forest_grass", "name": "Forest grass", "top": "hierba_del_bosque.png", "group": "green"},
	{"key": "mountain", "name": "Mountain", "top": "montana.png", "group": "green"},
	{"key": "dirt", "name": "Dirt", "top": "tierra.png"},
	{"key": "sand", "name": "Sand", "top": "arena.png", "cornice": "arena_cornisa.png", "group": "road"},
	{"key": "rock", "name": "Rock", "top": "_pie.png", "solid": true},
	{"key": "tile_gray", "name": "Gray tiles", "top": "baldosa_gris.png", "wall": "baldosa_pared.png",
		"cornice": "baldosa_cornisa.png", "group": "road"},
	{"key": "tile_light", "name": "Light tiles", "top": "baldosa_clara.png", "wall": "baldosa_pared.png",
		"cornice": "baldosa_cornisa.png", "group": "road"},
	{"key": "tile_plaza", "name": "Plaza tiles", "top": "baldosa_cornisa.png", "wall": "baldosa_pared.png",
		"cornice": "baldosa_cornisa.png", "group": "road"},
	{"key": "tile_dark", "name": "Dark tiles", "top": "baldosa_oscura.png", "wall": "baldosa_pared.png",
		"cornice": "baldosa_cornisa.png", "group": "road"},
	{"key": "tile_smooth", "name": "Smooth tiles", "top": "baldosa_lisa.png", "wall": "baldosa_pared.png",
		"cornice": "baldosa_cornisa.png", "group": "road"},
	{"key": "bridge", "name": "Bridge", "top": "puente.png", "cornice": "puente_cornisa.png", "group": "road"},
	{"key": "river", "name": "River [water]", "top": "rio.png", "frames": 4, "fps": 6.0, "group": "water"},
	{"key": "path", "name": "Path", "top": "camino.png", "cornice": "camino_cornisa.png",
		"border": "camino_borde47.png", "group": "road"},
	{"key": "stone_path", "name": "Stone path", "top": "camino_de_piedra.png",
		"border": "camino_de_piedra_borde47.png", "group": "road"},
	{"key": "trail", "name": "Trail", "top": "sendero.png", "border": "sendero_borde47.png", "group": "road"},
	{"key": "tiles", "name": "Tiles", "top": "baldosa.png", "wall": "baldosa_pared.png",
		"cornice": "baldosa_cornisa.png", "border": "baldosa_borde47.png", "group": "road"},
	{"key": "lake", "name": "Lake [water]", "top": "lago.png", "frames": 4, "fps": 3.0,
		"border": "lago_borde47.png", "group": "water"},
	{"key": "sea", "name": "Sea [water]", "top": "mar.png", "frames": 4, "fps": 3.0,
		"border": "mar_borde47.png", "group": "water"},
]

const OBJECTS := [
	{"key": "tree", "name": "Tree", "form": "cross", "sprite": "arbol.png"},
	{"key": "round_tree", "name": "Round tree", "form": "cross", "sprite": "arbol_de_hiun.png"},
	{"key": "pine", "name": "Pine", "form": "cross", "sprite": "pino.png"},
	{"key": "tall_pine", "name": "Tall pine", "form": "cross", "sprite": "pino_alto.png"},
	{"key": "bush", "name": "Bush", "form": "cross", "sprite": "arbusto.png", "height": 20.0},
	{"key": "pink_flowers", "name": "Pink flowers", "form": "cross", "sprite": "flores_rosas.png",
		"height": 12.0, "walkable": true},
	{"key": "fence", "name": "Fence", "form": "plane", "sprite": "valla.png", "height": 16.0},
	{"key": "big_rock", "name": "Big rock", "form": "plane", "sprite": "roca_grande.png", "height": 18.0},
	{"key": "sign", "name": "Sign", "form": "plane", "sprite": "cartel.png", "height": 16.0},
	{"key": "boulder", "name": "Boulder", "form": "block", "sprite": "_pared.png", "top": "_pie.png", "height": 16.0},
	{"key": "house_wall", "name": "House wall", "form": "block", "sprite": "pared_de_casa.png",
		"top": "pared_de_casa_tapa.png", "height": 32.0},
	{"key": "house_door", "name": "House door", "form": "block", "sprite": "puerta_de_casa.png",
		"top": "pared_de_casa_tapa.png", "height": 32.0},
	{"key": "hiun_tree", "name": "Aspertia tree", "form": "model", "model": "naturaleza/arbol", "size": 2},
	{"key": "mountain_tree", "name": "Mountain tree", "form": "model", "model": "naturaleza/arbol_monte", "size": 2},
	{"key": "blue_house", "name": "Blue roof house", "form": "model", "model": "exterior/aspertia_city/c12_build_01", "size": 2},
	{"key": "sandstone_house", "name": "Sandstone house", "form": "model", "model": "exterior/compartidos/t06_house_01", "size": 2},
	{"key": "brick_house", "name": "Brick house", "form": "model", "model": "exterior/compartidos/t06_house_02", "size": 2},
	{"key": "wood_sign", "name": "Wooden sign", "form": "model", "model": "exterior/carteles/sign01"},
	{"key": "town_sign", "name": "Town sign", "form": "model", "model": "exterior/carteles/sign03"},
	{"key": "mailbox", "name": "Mailbox", "form": "model", "model": "decorado/buzon_entero"},
	{"key": "bench", "name": "Bench", "form": "model", "model": "decorado/banco_00"},
	{"key": "planter", "name": "Planter", "form": "model", "model": "decorado/jardinera_02"},
	{"key": "blue_door", "name": "Blue door", "form": "model", "model": "exterior/puertas/door_c12_01", "shift": [8, 0, -4]},
	{"key": "wood_door", "name": "Wooden door", "form": "model", "model": "exterior/puertas/door_normal01", "shift": [9, 0, -11]},
	{"key": "lamp", "name": "Street lamp", "form": "model", "model": "decorado/farola_entera"},
	{"key": "crag", "name": "Crag", "form": "model", "model": "exterior/rocas/rock_01"},
	{"key": "stone", "name": "Stone", "form": "model", "model": "exterior/rocas/rock_02"},
]

var _shader: Shader
var _materials: Dictionary = {}
var _ids: Dictionary = {}
var _groups: Dictionary = {}
var _next_id: int = 0
var _pieces: PackedInt32Array


func _init() -> void:
	_shader = load(SHADER)
	_pieces = _piece_masks()
	var lib := MeshLibrary.new()
	for def: Dictionary in GROUND:
		_add_ground(lib, def)
	_add_item(lib, "wall", "Cliff wall", _build(func(b: Dictionary) -> void:
		_sides(b, _mat("_pared.png", MAP_SIDE), 0.0, 1.0)))
	_add_item(lib, "stairs", "Stairs [ramp]", _build(func(b: Dictionary) -> void:
		_ramp(b, _mat("_escalon.png", MAP_UV), _mat("_pared.png", MAP_SIDE))))
	_add_item(lib, "tile_stairs", "Tile stairs [ramp]", _build(func(b: Dictionary) -> void:
		_ramp(b, _mat("baldosa_escalon.png", MAP_UV), _mat("baldosa_pared.png", MAP_SIDE))))
	for def: Dictionary in OBJECTS:
		_add_object(lib, def)
	ResourceSaver.save(lib, OUT_LIB)
	print("saved ", OUT_LIB, " with ", lib.get_item_list().size(), " items")
	ResourceSaver.save(_make_scene(load(OUT_LIB)), OUT_MAP)
	print("saved ", OUT_MAP)
	quit()


func _mat(png: String, mapping: int, frames: int = 1, fps: float = 0.0) -> ShaderMaterial:
	var key: String = "%s/%d/%d/%s" % [png, mapping, frames, fps]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("tex", load(TILES + png))
	m.set_shader_parameter("mapping", mapping)
	m.set_shader_parameter("frames", frames)
	m.set_shader_parameter("fps", fps)
	_materials[key] = m
	return m


func _build(fill: Callable) -> ArrayMesh:
	var b: Dictionary = {}
	fill.call(b)
	return _finish(b)


func _finish(b: Dictionary) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for m: Material in b:
		var st: SurfaceTool = b[m]
		st.set_material(m)
		st.commit(mesh)
	return mesh


func _tool(b: Dictionary, m: Material) -> SurfaceTool:
	if not b.has(m):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		b[m] = st
	return b[m]


func _shade(n: Vector3) -> Color:
	if n.y > 0.5:
		return Color.WHITE
	if n.z > 0.5:
		return Color(0.86, 0.86, 0.86)
	if n.z < -0.5:
		return Color(0.7, 0.7, 0.7)
	return Color(0.78, 0.78, 0.78)


func _quad(b: Dictionary, m: Material, p: Array, uv: Array) -> void:
	var st: SurfaceTool = _tool(b, m)
	var n: Vector3 = (p[3] - p[0]).cross(p[1] - p[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(_shade(n))
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])


func _uv_rect(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


func _top(b: Dictionary, m: Material, y: float, uv: Array = _uv_rect(0, 0, 1, 1)) -> void:
	_quad(b, m, [Vector3(-0.5, y, -0.5), Vector3(0.5, y, -0.5), Vector3(0.5, y, 0.5), Vector3(-0.5, y, 0.5)], uv)


func _sides(b: Dictionary, m: Material, y0: float, y1: float, out: float = 0.0, uv_h: float = -1.0) -> void:
	var h: float = 0.5 + out
	var uv: Array = _uv_rect(0, 0, 1, uv_h if uv_h > 0.0 else y1 - y0)
	_quad(b, m, [Vector3(-h, y1, h), Vector3(h, y1, h), Vector3(h, y0, h), Vector3(-h, y0, h)], uv)
	_quad(b, m, [Vector3(h, y1, -h), Vector3(-h, y1, -h), Vector3(-h, y0, -h), Vector3(h, y0, -h)], uv)
	_quad(b, m, [Vector3(-h, y1, -h), Vector3(-h, y1, h), Vector3(-h, y0, h), Vector3(-h, y0, -h)], uv)
	_quad(b, m, [Vector3(h, y1, h), Vector3(h, y1, -h), Vector3(h, y0, -h), Vector3(h, y0, h)], uv)


func _ground_mesh(def: Dictionary, piece: int) -> ArrayMesh:
	return _build(func(b: Dictionary) -> void:
		_top(b, _mat(def.top, MAP_TOP, def.get("frames", 1), def.get("fps", 0.0)), 1.0)
		_sides(b, _mat(def.get("wall", "_pared.png"), MAP_SIDE), 0.0, 1.0)
		var cornice: String = def.get("cornice", "_cornisa.png")
		var ch: float = load(TILES + cornice).get_height() / PX
		_sides(b, _mat(cornice, MAP_UV), 1.0 - ch, 1.0, 0.004, ch)
		if piece >= 0:
			var cell := Vector2(piece % 8, piece / 8)
			_top(b, _mat(def.border, MAP_UV), 1.004, _uv_rect(cell.x, cell.y, cell.x + 1, cell.y + 1))
		for layer: Array in def.get("layers", []):
			_top(b, _mat(layer[0], MAP_TOP, layer[2], layer[3]), 1.0 + layer[1] / PX))


func _add_ground(lib: MeshLibrary, def: Dictionary) -> void:
	var shapes: Array = []
	if def.get("solid", false):
		shapes = _box_shape(Vector3(1.0, 1.0, 1.0), Vector3(0.0, 0.5, 0.0))
	_groups[def.key] = def.get("group", def.key)
	if not def.has("border"):
		_add_item(lib, def.key, def.name, _ground_mesh(def, -1), shapes)
		return
	for piece: int in _pieces.size():
		var mask: int = _pieces[piece]
		var key: String = "%s/%d" % [def.key, mask]
		var label: String = def.name if mask == 255 else "%s edge %s" % [def.name.get_slice(" [", 0), _mask_label(mask)]
		if mask != 255 and def.name.contains("["):
			label += " [" + def.name.get_slice("[", 1)
		_add_item(lib, key, label, _ground_mesh(def, -1 if mask == 255 else piece), shapes)
	_ids[def.key] = _ids["%s/255" % def.key]


func _mask_label(mask: int) -> String:
	var parts := PackedStringArray()
	for pair: Array in [[N, "N"], [E, "E"], [S, "S"], [W, "W"]]:
		if mask & pair[0] == 0:
			parts.append(pair[1])
	for pair: Array in [[NE, N, E, "NE"], [SE, S, E, "SE"], [SW, S, W, "SW"], [NW, N, W, "NW"]]:
		if mask & pair[1] != 0 and mask & pair[2] != 0 and mask & pair[0] == 0:
			parts.append("in " + pair[3])
	return " ".join(parts)


func _ramp(b: Dictionary, step: Material, wall: Material) -> void:
	var len: float = sqrt(2.0)
	_quad(b, step, [Vector3(-0.5, 1, -0.5), Vector3(0.5, 1, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)],
		_uv_rect(0, 0, 1, len))
	for x: float in [-0.5, 0.5]:
		var st: SurfaceTool = _tool(b, wall)
		var n := Vector3(signf(x), 0, 0)
		for p: Vector3 in [Vector3(x, 0, 0.5), Vector3(x, 1, -0.5), Vector3(x, 0, -0.5)]:
			st.set_color(_shade(n))
			st.set_normal(n)
			st.set_uv(Vector2.ZERO)
			st.add_vertex(p)
	_quad(b, wall, [Vector3(0.5, 1, -0.5), Vector3(-0.5, 1, -0.5), Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5)],
		_uv_rect(0, 0, 1, 1))


func _add_object(lib: MeshLibrary, def: Dictionary) -> void:
	var walkable: bool = def.get("walkable", false)
	if def.form == "model":
		_add_model(lib, def)
		return
	var tex: Texture2D = load(TILES + def.sprite)
	var tw: float = tex.get_width() / PX
	var th: float = tex.get_height() / PX
	var h: float = def.get("height", tex.get_height()) / PX
	var w: float = tw * h / th if def.form != "block" else 1.0
	var m: ShaderMaterial = _mat(def.sprite, MAP_UV)
	var b: Dictionary = {}
	if def.form == "block":
		_sides(b, m, 0.0, h, -0.02, h)
		_top(b, _mat(def.top, MAP_UV), h)
	else:
		_quad(b, m, [Vector3(-w / 2, h, 0), Vector3(w / 2, h, 0), Vector3(w / 2, 0, 0), Vector3(-w / 2, 0, 0)],
			_uv_rect(0, 0, tw, th))
	if def.form == "cross":
		_quad(b, m, [Vector3(0, h, w / 2), Vector3(0, h, -w / 2), Vector3(0, 0, -w / 2), Vector3(0, 0, w / 2)],
			_uv_rect(0, 0, tw, th))
	var mesh: ArrayMesh = _finish(b)
	var shapes: Array = [] if walkable else _box_shape(Vector3(0.9, maxf(h, 0.5), 0.9), Vector3(0, maxf(h, 0.5) / 2, 0))
	_add_item(lib, def.key, def.name, mesh, shapes)


func _add_model(lib: MeshLibrary, def: Dictionary) -> void:
	var scene: Node = (load(PROPS + def.model + "/model.glb") as PackedScene).instantiate()
	var shift: Array = def.get("shift", [0, 0, 0])
	var align: float = 0.5 if def.get("size", 1) == 2 else 0.0
	var offset := Vector3(shift[0] / PX + align, shift[1] / PX, shift[2] / PX + align)
	var place := Transform3D(Basis().scaled(Vector3.ONE / PX), offset)
	var mesh := ArrayMesh.new()
	var meshes: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
	for node: Node in meshes:
		var mi: MeshInstance3D = node as MeshInstance3D
		var xf: Transform3D = place * _transform_to(mi, scene)
		for s: int in mi.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, s, xf)
			var src: Material = mi.get_active_material(s)
			var mat: Material = src.duplicate() if src != null else null
			if mat is BaseMaterial3D:
				var bm: BaseMaterial3D = mat as BaseMaterial3D
				bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				bm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			st.set_material(mat)
			st.commit(mesh)
	scene.free()
	var box: AABB = mesh.get_aabb()
	var inset := Vector3(0.25, 0.0, 0.25)
	var size: Vector3 = (box.size - inset * 2.0).max(Vector3(0.5, 0.5, 0.5))
	_add_item(lib, def.key, def.name, mesh, _box_shape(size, box.get_center()))


func _transform_to(node: Node, top: Node) -> Transform3D:
	var xf := Transform3D()
	var n: Node = node
	while n != null:
		if n is Node3D:
			xf = (n as Node3D).transform * xf
		if n == top:
			break
		n = n.get_parent()
	return xf


func _box_shape(size: Vector3, center: Vector3) -> Array:
	var shape := BoxShape3D.new()
	shape.size = size
	return [shape, Transform3D(Basis(), center)]


func _add_item(lib: MeshLibrary, key: String, item_name: String, mesh: Mesh, shapes: Array = []) -> void:
	var id: int = _next_id
	_next_id += 1
	lib.create_item(id)
	lib.set_item_name(id, item_name)
	lib.set_item_mesh(id, mesh)
	lib.set_item_shapes(id, shapes)
	_ids[key] = id


func _reduce(mask: int) -> int:
	var m: int = mask & 0xff
	if m & N == 0 or m & E == 0:
		m &= ~NE
	if m & S == 0 or m & E == 0:
		m &= ~SE
	if m & S == 0 or m & W == 0:
		m &= ~SW
	if m & N == 0 or m & W == 0:
		m &= ~NW
	return m


func _piece_masks() -> PackedInt32Array:
	var seen: Dictionary = {}
	for m: int in 256:
		seen[_reduce(m)] = true
	var keys: Array = seen.keys()
	keys.sort()
	return PackedInt32Array(keys)


func _make_scene(lib: MeshLibrary) -> PackedScene:
	var root_node := TesseraMap3D.new()
	root_node.name = "Bw2TilesLab"
	var gm := GridMap.new()
	gm.name = "Terrain"
	gm.mesh_library = lib
	gm.cell_size = Vector3.ONE
	gm.cell_center_y = false
	root_node.add_child(gm)
	gm.owner = root_node
	var layout: Dictionary = _layout()
	var ground: Dictionary = layout.ground
	for cell: Vector2i in ground:
		var key: String = ground[cell]
		var id: int = _ids[key]
		if _ids.has(key + "/255"):
			id = _ids["%s/%d" % [key, _reduce(_mask_at(ground, cell, key))]]
		gm.set_cell_item(Vector3i(cell.x, 0, cell.y), id)
	for entry: Array in layout.upper:
		gm.set_cell_item(entry[0], _ids[entry[1]], entry[2] if entry.size() > 2 else 0)
	var env := WorldEnvironment.new()
	env.name = "Environment"
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("101820")
	root_node.add_child(env)
	env.owner = root_node
	var actors := Node3D.new()
	actors.name = "Actors"
	root_node.add_child(actors)
	actors.owner = root_node
	_actor(root_node, actors, "Player", "hero", Vector2i(13, 16), true, 0)
	_actor(root_node, actors, "Wanderer", "npc_blue", Vector2i(6, 16), false, 3, Vector2i(2, 2))
	_actor(root_node, actors, "Watcher", "npc_green", Vector2i(11, 9), false, 2)
	_actor(root_node, actors, "Hiker", "npc_purple", Vector2i(22, 5), false, 18)
	var packed := PackedScene.new()
	packed.pack(root_node)
	root_node.free()
	return packed


func _mask_at(ground: Dictionary, cell: Vector2i, key: String) -> int:
	var m: int = 0
	for i: int in NEIGHBORS.size():
		var other: Variant = ground.get(cell + NEIGHBORS[i])
		if other == null or _groups.get(other) == _groups.get(key):
			m |= 1 << i
	return m


func _layout() -> Dictionary:
	var ground: Dictionary = {}
	var upper: Array = []
	var size := Vector2i(28, 22)
	for z: int in size.y:
		for x: int in size.x:
			var c := Vector2i(x, z)
			var key: String = "grass"
			if (x * 7 + z * 13) % 17 == 0:
				key = "flowers"
			if x >= 3 and x <= 8 and z >= 14 and z <= 18:
				key = "tall_grass"
			if (x >= 12 and x <= 14 and z >= 10) or (z >= 9 and z <= 10 and x >= 4 and x <= 22):
				key = "path"
			if x >= 9 and x <= 17 and z >= 4 and z <= 8:
				key = "tiles"
			if x >= 17 and x <= 23 and z >= 13 and z <= 18 and not (x == 17 and z == 13) and not (x == 23 and z == 18):
				key = "lake"
			ground[c] = key
			var border: bool = x == 0 or z == 0 or x == size.x - 1 or z == size.y - 1
			if border and not (z == size.y - 1 and x >= 12 and x <= 14):
				upper.append([Vector3i(x, 1, z), "pine" if (x + z) % 2 == 0 else "tree"])
	for z: int in range(2, 8):
		for x: int in range(20, 27):
			upper.append([Vector3i(x, 1, z), "mountain"])
	upper.append([Vector3i(21, 1, 8), "stairs"])
	upper.append([Vector3i(24, 2, 3), "mountain_tree"])
	upper.append([Vector3i(5, 1, 4), "blue_house"])
	upper.append([Vector3i(16, 1, 2), "brick_house"])
	upper.append([Vector3i(9, 1, 11), "lamp"])
	upper.append([Vector3i(15, 1, 11), "lamp"])
	upper.append([Vector3i(11, 1, 12), "wood_sign"])
	upper.append([Vector3i(15, 1, 8), "bench"])
	upper.append([Vector3i(9, 1, 8), "mailbox"])
	upper.append([Vector3i(10, 1, 6), "planter"])
	upper.append([Vector3i(16, 1, 6), "planter"])
	upper.append([Vector3i(16, 1, 13), "crag"])
	upper.append([Vector3i(24, 1, 12), "stone"])
	upper.append([Vector3i(2, 1, 12), "hiun_tree"])
	for x: int in range(3, 9):
		upper.append([Vector3i(x, 1, 13), "fence"])
	upper.append([Vector3i(20, 1, 11), "pink_flowers"])
	upper.append([Vector3i(25, 1, 16), "bush"])
	return {"ground": ground, "upper": upper}


func _actor(root_node: Node, parent: Node, actor_name: String, sheet: String, cell: Vector2i,
		player: bool, code: int, area: Vector2i = Vector2i(-1, -1)) -> void:
	var a := TesseraActor3D.new()
	a.name = actor_name
	a.sheet = load("res://assets/characters/%s.png" % sheet)
	a.is_player = player
	a.move_code = code
	a.walk_area = area
	a.position = Vector3(cell.x + 0.5, 1.0, cell.y + 0.5)
	parent.add_child(a)
	a.owner = root_node
