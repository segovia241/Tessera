extends SceneTree

const TILES := "res://assets/bw2/tiles3d/"
const PROPS := "res://assets/bw2/campo/props/"
const SHADER := "res://addons/tessera_runtime/maps/t_tile_3d.gdshader"
const SHADER_TWO_SIDED := "res://addons/tessera_runtime/maps/t_tile_3d_two_sided.gdshader"
const MODEL_SHADERS := "res://addons/tessera_runtime/maps/t_model_3d%s.gdshader"
const GL_CLAMP := 33071
const GL_MIRROR := 33648
const STEP_KEYS: Array[String] = ["grass", "tall_grass", "flowers", "forest_grass", "mountain"]
const TOP_INSET := 10.0
const LIP_INSET := 5.0
const LIP_DROP := 4.0
const CHAMFER := 6.0
const OUT_LIB := "res://tilesets/bw2_tiles3d.res"
const OUT_COLLISION := "res://tilesets/collision_3d.tres"
const PX := 16.0
const MAP_UV := 0
const MAP_TOP := 1
const MAP_SIDE := 2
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
	{"key": "blue_house", "name": "Blue roof house", "form": "model", "model": "exterior/aspertia_city/c12_build_01", "size": 2,
		"box": [-34, -58, 56, 45]},
	{"key": "sandstone_house", "name": "Sandstone house", "form": "model", "model": "exterior/compartidos/t06_house_01", "size": 2},
	{"key": "brick_house", "name": "Brick house", "form": "model", "model": "exterior/compartidos/t06_house_02", "size": 2,
		"box": [-35, -40, 58, 29]},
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
var _autotile: Dictionary = {}
var _steps: Dictionary = {}
var _shader_two_sided: Shader


func _init() -> void:
	_shader = load(SHADER)
	_shader_two_sided = load(SHADER_TWO_SIDED)
	_pieces = TAutotile47.masks()
	var lib := MeshLibrary.new()
	for def: Dictionary in GROUND:
		_add_ground(lib, def)
	for def: Dictionary in GROUND:
		if def.key in STEP_KEYS:
			_add_steps(lib, def)
	_add_item(lib, "pond", "Pond [water pond]", _build(func(b: Dictionary) -> void:
		_top(b, _mat("arena.png", MAP_TOP), 0.5)
		_sides(b, _mat("_pared.png", MAP_SIDE), 0.0, 0.5)))
	_add_item(lib, "wall", "Cliff wall", _build(func(b: Dictionary) -> void:
		_sides(b, _mat("_pared.png", MAP_SIDE), 0.0, 1.0)))
	_add_item(lib, "stairs", "Stairs [ramp]", _build(func(b: Dictionary) -> void:
		_ramp(b, _mat("_escalon.png", MAP_UV, 1, 0.0, true), _mat("_pared.png", MAP_SIDE, 1, 0.0, true))))
	_add_item(lib, "tile_stairs", "Tile stairs [ramp]", _build(func(b: Dictionary) -> void:
		_ramp(b, _mat("baldosa_escalon.png", MAP_UV, 1, 0.0, true), _mat("baldosa_pared.png", MAP_SIDE, 1, 0.0, true))))
	_add_item(lib, "grass_slope", "Grass slope [ramp]", _build(func(b: Dictionary) -> void:
		_ramp(b, _mat("hierba.png", MAP_TOP, 1, 0.0, true), _mat("_pared.png", MAP_SIDE, 1, 0.0, true))))
	_add_item(lib, "path_slope", "Path slope [ramp]", _build(func(b: Dictionary) -> void:
		_ramp(b, _mat("camino.png", MAP_TOP, 1, 0.0, true), _mat("_pared.png", MAP_SIDE, 1, 0.0, true))))
	for def: Dictionary in OBJECTS:
		_add_object(lib, def)
	lib.set_meta(&"tessera_items", _ids)
	lib.set_meta(&"tessera_autotile", _autotile)
	lib.set_meta(&"tessera_steps", _steps)
	lib.set_meta(&"tessera_pond", {"ground": load(TILES + "hierba.png"), "radius": 8.0, "reflection": 0.55})
	ResourceSaver.save(lib, OUT_LIB)
	print("saved ", OUT_LIB, " with ", lib.get_item_list().size(), " items")
	ResourceSaver.save(_collision_library(), OUT_COLLISION)
	print("saved ", OUT_COLLISION)
	quit()


func _collision_library() -> MeshLibrary:
	var lib := MeshLibrary.new()
	for pair: Array in [[0, "Blocked", Color(1.0, 0.2, 0.2, 0.45)], [1, "Free [free]", Color(0.2, 1.0, 0.4, 0.45)]]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = pair[2]
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.9, 0.9)
		box.material = mat
		var st := SurfaceTool.new()
		st.append_from(box, 0, Transform3D(Basis(), Vector3(0.0, 0.45, 0.0)))
		st.set_material(mat)
		lib.create_item(pair[0])
		lib.set_item_name(pair[0], pair[1])
		lib.set_item_mesh(pair[0], st.commit())
	return lib


func _mat(png: String, mapping: int, frames: int = 1, fps: float = 0.0, two_sided: bool = false) -> ShaderMaterial:
	var key: String = "%s/%d/%d/%s/%s" % [png, mapping, frames, fps, two_sided]
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	m.shader = _shader_two_sided if two_sided else _shader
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


func _shade(_n: Vector3) -> Color:
	return Color.WHITE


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
	var ids := PackedInt32Array()
	for mask: int in _pieces:
		ids.append(_ids["%s/%d" % [def.key, mask]])
	_autotile[def.key] = ids
	_ids[def.key] = _ids["%s/255" % def.key]


func _add_steps(lib: MeshLibrary, def: Dictionary) -> void:
	var ids := PackedInt32Array()
	for mask: int in _pieces:
		if mask == 255:
			ids.append(_ids[def.key])
			continue
		var label: String = "%s step %s" % [def.name.get_slice(" [", 0), _mask_label(mask)]
		if def.name.contains("["):
			label += " [" + def.name.get_slice("[", 1)
		var key: String = "%s_step/%d" % [def.key, mask]
		_add_item(lib, key, label, _step_mesh(def, mask))
		ids.append(_ids[key])
	_steps[def.key] = ids


func _ds(x: float, y: float, z: float) -> Vector3:
	return Vector3(x / PX - 0.5, y / PX, z / PX - 0.5)


func _step_mesh(def: Dictionary, mask: int) -> ArrayMesh:
	var corners: Array[Vector3] = [Vector3(0, 16, 0), Vector3(16, 16, 0), Vector3(16, 16, 16), Vector3(0, 16, 16)]
	var normals: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
	var side_bits: Array[int] = [TAutotile47.N, TAutotile47.E, TAutotile47.S, TAutotile47.W]
	var corner_bits: Array[int] = [TAutotile47.NW, TAutotile47.NE, TAutotile47.SE, TAutotile47.SW]
	var edge: Array[bool] = []
	for l: int in 4:
		edge.append(mask & side_bits[l] == 0)
	var poli: Array[Vector3] = []
	for k: int in 4:
		var v: Vector3 = corners[k]
		for l: int in [(k + 3) % 4, k]:
			if edge[l]:
				v -= normals[l] * TOP_INSET
		poli.append(v)
	var contour: Array[Vector3] = []
	var nooks: Array[int] = []
	for k: int in 4:
		var n1: Vector3 = normals[(k + 3) % 4]
		var n2: Vector3 = normals[k]
		if not edge[(k + 3) % 4] and not edge[k] and mask & corner_bits[k] == 0:
			nooks.append(k)
			contour.append(corners[k] - n2 * TOP_INSET)
			contour.append(corners[k] - n1 * TOP_INSET)
		else:
			contour.append(poli[k])
	var cornice: String = def.get("cornice", "_cornisa.png")
	var low: String = "_pared_baja.png"
	var b: Dictionary = {}
	var top_mat: ShaderMaterial = _mat(def.top, MAP_TOP, def.get("frames", 1), def.get("fps", 0.0))
	var floor_corners: Array[Vector3] = []
	for v: Vector3 in corners:
		floor_corners.append(Vector3(v.x, 0, v.z))
	_fan(b, top_mat, floor_corners, 0.0)
	_fan(b, top_mat, contour, 0.0)
	for layer: Array in def.get("layers", []):
		_fan(b, _mat(layer[0], MAP_TOP, layer[2], layer[3]), contour, layer[1])
	var drop := Vector3(0, LIP_DROP, 0)
	for l: int in 4:
		if not edge[l]:
			continue
		var n: Vector3 = normals[l]
		var a: Vector3 = corners[l]
		var c: Vector3 = corners[(l + 1) % 4]
		var la: Vector3 = a - n * LIP_INSET - drop
		var lb: Vector3 = c - n * LIP_INSET - drop
		var pa := Vector3(a.x, 0, a.z)
		var pb := Vector3(c.x, 0, c.z)
		if edge[(l + 3) % 4]:
			la -= normals[(l + 3) % 4] * LIP_INSET
			pa -= normals[(l + 3) % 4] * CHAMFER
		if edge[(l + 1) % 4]:
			lb -= normals[(l + 1) % 4] * LIP_INSET
			pb -= normals[(l + 1) % 4] * CHAMFER
		var along_x: bool = n.z != 0
		_strip(b, cornice, poli[l], poli[(l + 1) % 4], la, lb, along_x, n)
		_strip(b, low, la, lb, pa, pb, along_x, n)
	for k: int in 4:
		var n1: Vector3 = normals[(k + 3) % 4]
		var n2: Vector3 = normals[k]
		var corner: Vector3 = corners[k]
		if edge[(k + 3) % 4] and edge[k]:
			var top: Vector3 = corner - (n1 + n2) * LIP_INSET - drop
			var foot := Vector3(corner.x, 0, corner.z)
			_strip(b, low, top, top, foot - n2 * CHAMFER, foot - n1 * CHAMFER, true, n1 + n2)
	for k: int in nooks:
		var n1: Vector3 = normals[(k + 3) % 4]
		var n2: Vector3 = normals[k]
		var corner: Vector3 = corners[k]
		var m1: Vector3 = corner - n2 * LIP_INSET - drop
		var m2: Vector3 = corner - n1 * LIP_INSET - drop
		var foot := Vector3(corner.x, 0, corner.z)
		_strip(b, cornice, corner - n2 * TOP_INSET, corner - n1 * TOP_INSET, m1, m2, true, -(n1 + n2))
		_strip(b, low, m1, m2, foot, foot, true, -(n1 + n2))
	return _finish(b)


func _fan(b: Dictionary, m: Material, contour: Array[Vector3], lift: float) -> void:
	for i: int in range(1, contour.size() - 1):
		_tri(b, m, [contour[0], contour[i], contour[i + 1]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP, lift)


func _strip(b: Dictionary, png: String, ta: Vector3, tb: Vector3, ba: Vector3, bb: Vector3, along_x: bool, out: Vector3) -> void:
	var rows: float = load(TILES + png).get_height() - 0.01
	var m: ShaderMaterial = _mat(png, MAP_UV)
	var u := func(v: Vector3) -> float: return v.x if along_x else v.z
	var want: Vector3 = out.normalized() + Vector3.UP
	_tri(b, m, [ta, tb, bb], [Vector2(u.call(ta), 0), Vector2(u.call(tb), 0), Vector2(u.call(bb), rows)], want, 0.0)
	_tri(b, m, [ta, bb, ba], [Vector2(u.call(ta), 0), Vector2(u.call(bb), rows), Vector2(u.call(ba), rows)], want, 0.0)


func _tri(b: Dictionary, m: Material, ds: Array, texels: Array, want: Vector3, lift: float) -> void:
	var p: Array[Vector3] = []
	for v: Vector3 in ds:
		p.append(_ds(v.x, v.y + lift, v.z))
	var uv: Array[Vector2] = []
	for t: Vector2 in texels:
		uv.append(t / PX)
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length() < 0.000001:
		return
	if n.dot(want) < 0.0:
		p = [p[0], p[2], p[1]]
		uv = [uv[0], uv[2], uv[1]]
		n = -n
	var st: SurfaceTool = _tool(b, m)
	for i: int in 3:
		st.set_color(Color.WHITE)
		st.set_normal(n.normalized())
		st.set_uv(uv[i])
		st.add_vertex(p[i])


func _mask_label(mask: int) -> String:
	var parts := PackedStringArray()
	for pair: Array in [[TAutotile47.N, "N"], [TAutotile47.E, "E"], [TAutotile47.S, "S"], [TAutotile47.W, "W"]]:
		if mask & pair[0] == 0:
			parts.append(pair[1])
	for pair: Array in [[TAutotile47.NE, TAutotile47.N, TAutotile47.E, "NE"], [TAutotile47.SE, TAutotile47.S, TAutotile47.E, "SE"],
			[TAutotile47.SW, TAutotile47.S, TAutotile47.W, "SW"], [TAutotile47.NW, TAutotile47.N, TAutotile47.W, "NW"]]:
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
	var m: ShaderMaterial = _mat(def.sprite, MAP_UV, 1, 0.0, true)
	var b: Dictionary = {}
	if def.form == "block":
		_sides(b, m, 0.0, h, -0.02, h)
		_top(b, _mat(def.top, MAP_UV, 1, 0.0, true), h)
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
	var wraps: Dictionary = _glb_wraps(PROPS + def.model + "/model.glb")
	var meshes: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
	for node: Node in meshes:
		var mi: MeshInstance3D = node as MeshInstance3D
		var xf: Transform3D = place * _transform_to(mi, scene)
		for s: int in mi.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, s, xf)
			var src: Material = mi.get_active_material(s)
			st.set_material(_ds_material(src as BaseMaterial3D, wraps) if src is BaseMaterial3D else src)
			st.commit(mesh)
	scene.free()
	var box: AABB = mesh.get_aabb()
	var inset := Vector3(0.25, 0.0, 0.25)
	var size: Vector3 = (box.size - inset * 2.0).max(Vector3(0.5, 0.5, 0.5))
	var center: Vector3 = box.get_center()
	if def.has("box"):
		var r: Array = def.box
		size = Vector3((r[2] - r[0]) / PX, box.size.y, (r[3] - r[1]) / PX)
		center = Vector3(offset.x + (r[0] + r[2]) / 2.0 / PX, center.y, offset.z + (r[1] + r[3]) / 2.0 / PX)
	_add_item(lib, def.key, def.name, mesh, _box_shape(size, center))


func _ds_material(base: BaseMaterial3D, wraps: Dictionary) -> Material:
	var key: String = "ds/%d" % base.get_instance_id()
	if _materials.has(key):
		return _materials[key]
	var blend: bool = base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA \
		or base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	var two_sided: bool = base.cull_mode == BaseMaterial3D.CULL_DISABLED
	var variant: String = ("_blend" if blend else "") + ("_two_sided" if two_sided else "")
	var m := ShaderMaterial.new()
	m.resource_name = base.resource_name
	m.shader = load(MODEL_SHADERS % variant)
	m.set_shader_parameter("tex", base.albedo_texture)
	m.set_shader_parameter("has_texture", base.albedo_texture != null)
	m.set_shader_parameter("color", base.albedo_color)
	var w: Array = wraps.get(base.resource_name, [10497, 10497])
	m.set_shader_parameter("wrap", Vector2i(_wrap_mode(w[0]), _wrap_mode(w[1])))
	m.set_shader_parameter("cutoff", 0.5 if base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.02)
	_materials[key] = m
	return m


func _wrap_mode(gl: int) -> int:
	if gl == GL_CLAMP:
		return 0
	if gl == GL_MIRROR:
		return 2
	return 1


func _glb_wraps(path: String) -> Dictionary:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var out: Dictionary = {}
	if bytes.size() < 20:
		return out
	var size: int = bytes.decode_u32(12)
	var json: Dictionary = JSON.parse_string(bytes.slice(20, 20 + size).get_string_from_utf8())
	var textures: Array = json.get("textures", [])
	var samplers: Array = json.get("samplers", [])
	for mat: Dictionary in json.get("materials", []):
		var info: Dictionary = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture", {})
		if not info.has("index"):
			continue
		var tex: Dictionary = textures[int(info.index)]
		var sampler: Dictionary = samplers[int(tex.sampler)] if tex.has("sampler") else {}
		out[mat.get("name", "")] = [int(sampler.get("wrapS", 10497)), int(sampler.get("wrapT", 10497))]
	return out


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
