extends SceneTree

const T := 16
const ATLAS_COLS := 8
const ATLAS_ROWS := 2
const GRASS := 0
const PATH := 1
const FLOWERS := 2
const WATER := 3
const EARTH := 4
const TALL := 5
const TRUNK := 6
const LEAVES := 7
const WALL := 8
const ROOF := 9
const DOOR := 10
const WINDOW := 11
const ROCK := 12

const W := 24
const H := 18

var _material: StandardMaterial3D


func _init() -> void:
	var out_lib: String = "res://tilesets/bw2_blocks.tres"
	var out_scene: String = "res://maps/gridmap_lab.tscn"
	_material = StandardMaterial3D.new()
	_material.albedo_texture = ImageTexture.create_from_image(_make_atlas())
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_material.roughness = 1.0
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lib := _make_library()
	ResourceSaver.save(lib, out_lib)
	lib = load(out_lib)
	ResourceSaver.save(_make_scene(lib), out_scene)
	print("saved ", out_lib, " and ", out_scene)
	quit()


func _make_atlas() -> Image:
	var img := Image.create_empty(T * ATLAS_COLS, T * ATLAS_ROWS, false, Image.FORMAT_RGBA8)
	for y: int in T:
		for x: int in T:
			var n: int = _hash(x, y, 1)
			_put(img, GRASS, x, y, _pick(n, [Color("58c048"), Color("50b040"), Color("68d058"), Color("58c048")]))
			var path_c: Color = _pick(n, [Color("e0c888"), Color("d8c080"), Color("e8d098"), Color("e0c888")])
			_put(img, PATH, x, y, path_c)
			var flower: Color = _pick(n, [Color("58c048"), Color("50b040"), Color("68d058"), Color("58c048")])
			if (x % 8 == 2 and y % 8 == 3) or (x % 8 == 6 and y % 8 == 7):
				flower = Color("f8f8f8") if (x + y) % 16 < 8 else Color("f86868")
			elif (x % 8 == 2 and (y % 8 == 2 or y % 8 == 4)) or (x % 8 == 6 and (y % 8 == 6 or y % 8 == 0)):
				flower = Color("f8d830")
			_put(img, FLOWERS, x, y, flower)
			var wave: bool = (x + (y / 4) * 3) % 8 < 2 and y % 4 == 1
			_put(img, WATER, x, y, Color("a8e0f8") if wave else _pick(n, [Color("4890e0"), Color("4088d8"), Color("4890e0"), Color("5098e8")]))
			var earth: Color = _pick(n, [Color("b07840"), Color("a06830"), Color("b88048"), Color("986030")])
			if y < 3 or (y == 3 and n % 3 == 0):
				earth = Color("50b040")
			_put(img, EARTH, x, y, earth)
			var blade: bool = (x * 3 + y) % 5 < 2
			_put(img, TALL, x, y, Color("308828") if blade else _pick(n, [Color("48a838"), Color("40a030"), Color("50b040"), Color("48a838")]))
			_put(img, TRUNK, x, y, Color("704020") if x % 5 == 0 else Color("905830"))
			var leaf: Color = _pick(n, [Color("288830"), Color("309838"), Color("207828"), Color("38a840")])
			_put(img, LEAVES, x, y, leaf)
			_put(img, WALL, x, y, Color("d8d0c0") if y % 4 != 3 else Color("b8b0a0"))
			_put(img, ROOF, x, y, Color("d84838") if y % 4 != 3 else Color("a83028"))
			var door: Color = Color("d8d0c0")
			if x >= 4 and x < 12 and y >= 3:
				door = Color("885028") if x != 4 and x != 11 and y != 3 else Color("583010")
			_put(img, DOOR, x, y, door)
			var window: Color = Color("d8d0c0") if y % 4 != 3 else Color("b8b0a0")
			if x >= 4 and x < 12 and y >= 4 and y < 11:
				window = Color("78b8f0") if x != 4 and x != 11 and y != 4 and y != 10 and x != 8 else Color("486078")
			_put(img, WINDOW, x, y, window)
			_put(img, ROCK, x, y, _pick(n, [Color("a09080"), Color("908070"), Color("b0a090"), Color("887868")]))
	return img


func _hash(x: int, y: int, s: int) -> int:
	var h: int = (x * 374761393 + y * 668265263 + s * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 16)


func _pick(n: int, colors: Array) -> Color:
	return colors[n % colors.size()]


func _put(img: Image, tile: int, x: int, y: int, c: Color) -> void:
	img.set_pixel((tile % ATLAS_COLS) * T + x, (tile / ATLAS_COLS) * T + y, c)


func _uv(tile: int) -> Rect2:
	var size := Vector2(1.0 / ATLAS_COLS, 1.0 / ATLAS_ROWS)
	return Rect2(Vector2(tile % ATLAS_COLS, tile / ATLAS_COLS) * size, size)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tile: int) -> void:
	var r: Rect2 = _uv(tile)
	var n: Vector3 = (d - a).cross(b - a).normalized()
	var uvs: Array[Vector2] = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var pts: Array[Vector3] = [a, b, c, d]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])


func _box(st: SurfaceTool, lo: Vector3, hi: Vector3, top: int, side: int, front: int = -1) -> void:
	var f: int = side if front < 0 else front
	_quad(st, Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), top)
	_quad(st, Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), f)
	_quad(st, Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), side)
	_quad(st, Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, lo.y, lo.z), side)
	_quad(st, Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), side)


func _mesh(build: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	build.call(st)
	st.set_material(_material)
	return st.commit()


func _make_library() -> MeshLibrary:
	var lib := MeshLibrary.new()
	var half := 0.5
	var ground := func(top: int) -> ArrayMesh:
		return _mesh(func(st: SurfaceTool) -> void: _box(st, Vector3(-half, 0, -half), Vector3(half, 1, half), top, EARTH))
	_add(lib, 0, "grass", ground.call(GRASS))
	_add(lib, 1, "path", ground.call(PATH))
	_add(lib, 2, "flowers", ground.call(FLOWERS))
	_add(lib, 3, "water", _mesh(func(st: SurfaceTool) -> void:
		_box(st, Vector3(-half, 0, -half), Vector3(half, 0.8, half), WATER, WATER)))
	_add(lib, 4, "rock_ground", _mesh(func(st: SurfaceTool) -> void:
		_box(st, Vector3(-half, 0, -half), Vector3(half, 1, half), GRASS, ROCK)))
	_add(lib, 5, "tall_grass", _mesh(_build_tall_grass))
	var tree_shape := BoxShape3D.new()
	tree_shape.size = Vector3(0.9, 2.0, 0.9)
	_add(lib, 6, "tree", _mesh(_build_tree), [tree_shape, Transform3D(Basis(), Vector3(0, 1, 0))])
	var house_shape := BoxShape3D.new()
	house_shape.size = Vector3(3.0, 2.0, 3.0)
	_add(lib, 7, "house", _mesh(_build_house), [house_shape, Transform3D(Basis(), Vector3(0, 1, 0))])
	return lib


func _build_tall_grass(st: SurfaceTool) -> void:
	for i: int in 4:
		var x0: float = -0.5 + i * 0.25
		_box(st, Vector3(x0 + 0.02, 0, -0.45), Vector3(x0 + 0.23, 0.45 + (i % 2) * 0.08, 0.45), TALL, TALL)


func _build_tree(st: SurfaceTool) -> void:
	_box(st, Vector3(-0.15, 0, -0.15), Vector3(0.15, 0.6, 0.15), TRUNK, TRUNK)
	_box(st, Vector3(-0.5, 0.6, -0.5), Vector3(0.5, 1.4, 0.5), LEAVES, LEAVES)
	_box(st, Vector3(-0.3, 1.4, -0.3), Vector3(0.3, 1.9, 0.3), LEAVES, LEAVES)


func _build_house(st: SurfaceTool) -> void:
	var lo := Vector3(-1.45, 0, -1.45)
	var hi := Vector3(1.45, 1.6, 1.45)
	_box(st, lo, hi, WALL, WINDOW, WALL)
	_quad(st, Vector3(-0.35, 1.0, 1.451), Vector3(0.35, 1.0, 1.451), Vector3(0.35, 0.0, 1.451), Vector3(-0.35, 0.0, 1.451), DOOR)
	var eave: float = 1.65
	var y0: float = hi.y
	var y1: float = 2.7
	_quad(st, Vector3(-eave, y1, 0), Vector3(eave, y1, 0), Vector3(eave, y0, eave), Vector3(-eave, y0, eave), ROOF)
	_quad(st, Vector3(eave, y1, 0), Vector3(-eave, y1, 0), Vector3(-eave, y0, -eave), Vector3(eave, y0, -eave), ROOF)
	for sx: float in [-1.45, 1.45]:
		var s: float = signf(sx)
		var a := Vector3(sx, y0, eave * -s)
		var b := Vector3(sx, y0, eave * s)
		var c := Vector3(sx, y1, 0)
		var r: Rect2 = _uv(WALL)
		var n := Vector3(s, 0, 0)
		for p: Vector3 in [a, c, b]:
			st.set_normal(n)
			st.set_uv(r.position + r.size * Vector2(0.5, 0.5))
			st.add_vertex(p)


func _add(lib: MeshLibrary, id: int, item_name: String, mesh: Mesh, shapes: Array = []) -> void:
	lib.create_item(id)
	lib.set_item_name(id, item_name)
	lib.set_item_mesh(id, mesh)
	lib.set_item_shapes(id, shapes)


func _make_scene(lib: MeshLibrary) -> PackedScene:
	var root := TesseraMap3D.new()
	root.name = "GridMapLab"
	var gm := GridMap.new()
	gm.name = "Terrain"
	gm.mesh_library = lib
	gm.cell_size = Vector3.ONE
	gm.cell_center_y = false
	root.add_child(gm)
	gm.owner = root
	for z: int in H:
		for x: int in W:
			gm.set_cell_item(Vector3i(x, 0, z), _ground_at(x, z))
			var top: int = _object_at(x, z)
			if top >= 0:
				gm.set_cell_item(Vector3i(x, 1, z), top)
			if _plateau(x, z):
				gm.set_cell_item(Vector3i(x, 1, z), 4)
				if (x == 20 and z == 1) or (x == 22 and z == 3):
					gm.set_cell_item(Vector3i(x, 2, z), 6)
	var light := DirectionalLight3D.new()
	light.name = "Sun"
	light.rotation_degrees = Vector3(-55, -30, 0)
	light.light_energy = 1.1
	light.shadow_enabled = true
	root.add_child(light)
	light.owner = root
	var env := WorldEnvironment.new()
	env.name = "Environment"
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("88c8f0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c8d8f0")
	env.environment.ambient_light_energy = 0.55
	root.add_child(env)
	env.owner = root
	var actors := Node3D.new()
	actors.name = "Actors"
	root.add_child(actors)
	actors.owner = root
	_actor(root, actors, "Player", "hero", Vector2i(11, 10), TDir.DOWN, true, 0)
	_actor(root, actors, "Wanderer", "npc_blue", Vector2i(14, 12), TDir.DOWN, false, 3, Vector2i(2, 2))
	_actor(root, actors, "Watcher", "npc_green", Vector2i(8, 9), TDir.DOWN, false, 2)
	_actor(root, actors, "Spinner", "npc_purple", Vector2i(18, 3), TDir.DOWN, false, 18)
	var packed := PackedScene.new()
	packed.pack(root)
	root.free()
	return packed


func _actor(root: Node, parent: Node, actor_name: String, sheet: String, cell: Vector2i, dir: int,
		player: bool, code: int, area: Vector2i = Vector2i(-1, -1)) -> void:
	var a := TesseraActor3D.new()
	a.name = actor_name
	a.sheet = load("res://assets/characters/%s.png" % sheet)
	a.facing = dir
	a.is_player = player
	a.move_code = code
	a.walk_area = area
	a.position = Vector3(cell.x + 0.5, 1.0, cell.y + 0.5)
	parent.add_child(a)
	a.owner = root


func _plateau(x: int, z: int) -> bool:
	return x >= 16 and x < W - 1 and z >= 1 and z < 6


func _ground_at(x: int, z: int) -> int:
	if x >= 3 and x < 8 and z >= 12 and z < 16:
		return 3
	if x == 11 or (z == 8 and x > 0 and x < W - 1):
		return 1
	if (x + z * 3) % 11 == 0:
		return 2
	return 0


func _object_at(x: int, z: int) -> int:
	if x == 5 and z == 5:
		return 7
	if x == 0 or x == W - 1 or z == 0 or z == H - 1:
		return -1 if x == 11 and z == H - 1 else 6
	if x >= 14 and x < 20 and z >= 10 and z < 15 and not (x == 16 and z == 12):
		return 5
	return -1
