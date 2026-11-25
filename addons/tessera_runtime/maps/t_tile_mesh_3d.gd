class_name TTileMesh3D
extends RefCounted
## Builds the mesh of each piece of a TTileset3D: one cell wide, with its floor at y 0 and its top at
## y 1. Every surface uses the tile shader (the exact texel, unshaded), so a mesh is one surface per
## texture. Lengths inside a cell are in sixteenths of a cell, as in the tileset.
##
## A ground piece is a box: the top, the walls and the lip strip along them. With `border`, the edge
## piece of its neighbor mask goes just above the top. A step piece is what a ground tile with `steps`
## looks like next to lower ground, as in BW2: the top ends TOP_INSET before each low side, a lip
## drops LIP_DROP to LIP_INSET from the side and a bank slopes from there to the foot at the side. A
## corner that sticks out is cut diagonally by CHAMFER and an inner corner is closed with its own
## diagonal piece. Which sides are low comes from a TAutotile47 mask of the neighbors that are not lower.

const UNIT: float = 16.0
const TOP_INSET: float = 10.0
const LIP_INSET: float = 5.0
const LIP_DROP: float = 4.0
const CHAMFER: float = 6.0
const LIFT: float = 0.004
const MAP_UV: int = 0
const MAP_TOP: int = 1
const MAP_SIDE: int = 2
const SHADER: Shader = preload("res://addons/tessera_runtime/maps/t_tile_3d.gdshader")
const SHADER_TWO_SIDED: Shader = preload("res://addons/tessera_runtime/maps/t_tile_3d_two_sided.gdshader")
const NORMALS: Array[Vector3] = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)]
const SIDE_BITS: Array[int] = [TAutotile47.N, TAutotile47.E, TAutotile47.S, TAutotile47.W]
const CORNER_BITS: Array[int] = [TAutotile47.NW, TAutotile47.NE, TAutotile47.SE, TAutotile47.SW]

var tileset: TTileset3D

var _materials: Dictionary[String, ShaderMaterial] = {}
var _surfaces: Dictionary[Material, SurfaceTool] = {}


func _init(p_tileset: TTileset3D) -> void:
	tileset = p_tileset


func material(png: String, mapping: int, frames: int = 1, fps: float = 0.0, two_sided: bool = false) -> ShaderMaterial:
	var key: String = "%s/%d/%d/%s/%s" % [png, mapping, frames, fps, two_sided]
	if _materials.has(key):
		return _materials[key]
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SHADER_TWO_SIDED if two_sided else SHADER
	m.set_shader_parameter("tex", tileset.texture(png))
	m.set_shader_parameter("mapping", mapping)
	m.set_shader_parameter("frames", frames)
	m.set_shader_parameter("fps", fps)
	_materials[key] = m
	return m


func top_height(def: Dictionary) -> float:
	return 1.0 - float(def.get("sunk", 0.0)) / UNIT


func ground(def: Dictionary, piece: int = -1) -> ArrayMesh:
	var y: float = top_height(def)
	_top(_top_material(def), y)
	_sides(material(tileset.wall_of(def), MAP_SIDE), 0.0, y)
	var lip: String = tileset.lip_of(def)
	if not lip.is_empty() and y >= 1.0:
		var rows: float = tileset.texture(lip).get_height() / UNIT
		_sides(material(lip, MAP_UV), 1.0 - rows, 1.0, LIFT, rows)
	if piece >= 0:
		var cell: Vector2 = Vector2(piece % 8, piece / 8)
		_top(material(def.border, MAP_UV), y + LIFT, _uv_rect(cell.x, cell.y, cell.x + 1, cell.y + 1))
	for layer: Array in def.get("layers", []):
		_top(_layer_material(layer), y + float(layer[1]) / UNIT)
	return _commit()


func wall() -> ArrayMesh:
	_sides(material(tileset.wall, MAP_SIDE), 0.0, 1.0)
	return _commit()


func step(def: Dictionary, mask: int) -> ArrayMesh:
	var corners: Array[Vector3] = [Vector3(0, UNIT, 0), Vector3(UNIT, UNIT, 0), Vector3(UNIT, UNIT, UNIT), Vector3(0, UNIT, UNIT)]
	var low: Array[bool] = []
	for l: int in 4:
		low.append(mask & SIDE_BITS[l] == 0)
	var inset: Array[Vector3] = []
	for k: int in 4:
		var v: Vector3 = corners[k]
		for l: int in [(k + 3) % 4, k]:
			if low[l]:
				v -= NORMALS[l] * TOP_INSET
		inset.append(v)
	var contour: Array[Vector3] = []
	var nooks: Array[int] = []
	for k: int in 4:
		if not low[(k + 3) % 4] and not low[k] and mask & CORNER_BITS[k] == 0:
			nooks.append(k)
			contour.append(corners[k] - NORMALS[k] * TOP_INSET)
			contour.append(corners[k] - NORMALS[(k + 3) % 4] * TOP_INSET)
		else:
			contour.append(inset[k])
	var lip: String = tileset.lip_of(def)
	var bank: String = tileset.low_wall if not tileset.low_wall.is_empty() else tileset.wall_of(def)
	var top: ShaderMaterial = _top_material(def)
	var foot: Array[Vector3] = []
	for v: Vector3 in corners:
		foot.append(Vector3(v.x, 0, v.z))
	_fan(top, foot, 0.0)
	_fan(top, contour, 0.0)
	for layer: Array in def.get("layers", []):
		_fan(_layer_material(layer), contour, float(layer[1]))
	var drop: Vector3 = Vector3(0, LIP_DROP, 0)
	for l: int in 4:
		if not low[l]:
			continue
		var n: Vector3 = NORMALS[l]
		var before: Vector3 = NORMALS[(l + 3) % 4]
		var after: Vector3 = NORMALS[(l + 1) % 4]
		var a: Vector3 = corners[l]
		var c: Vector3 = corners[(l + 1) % 4]
		var la: Vector3 = a - n * LIP_INSET - drop
		var lb: Vector3 = c - n * LIP_INSET - drop
		var fa: Vector3 = Vector3(a.x, 0, a.z)
		var fb: Vector3 = Vector3(c.x, 0, c.z)
		if low[(l + 3) % 4]:
			la -= before * LIP_INSET
			fa -= before * CHAMFER
		if low[(l + 1) % 4]:
			lb -= after * LIP_INSET
			fb -= after * CHAMFER
		_strip(lip, inset[l], inset[(l + 1) % 4], la, lb, n.z != 0, n)
		_strip(bank, la, lb, fa, fb, n.z != 0, n)
	for k: int in 4:
		var n1: Vector3 = NORMALS[(k + 3) % 4]
		var n2: Vector3 = NORMALS[k]
		var corner: Vector3 = corners[k]
		var base: Vector3 = Vector3(corner.x, 0, corner.z)
		if low[(k + 3) % 4] and low[k]:
			var tip: Vector3 = corner - (n1 + n2) * LIP_INSET - drop
			_strip(bank, tip, tip, base - n2 * CHAMFER, base - n1 * CHAMFER, true, n1 + n2)
		elif k in nooks:
			var m1: Vector3 = corner - n2 * LIP_INSET - drop
			var m2: Vector3 = corner - n1 * LIP_INSET - drop
			_strip(lip, corner - n2 * TOP_INSET, corner - n1 * TOP_INSET, m1, m2, true, -(n1 + n2))
			_strip(bank, m1, m2, base, base, true, -(n1 + n2))
	return _commit()


func ramp(def: Dictionary) -> ArrayMesh:
	var top: ShaderMaterial = material(def.top, MAP_TOP if def.get("world", false) else MAP_UV, 1, 0.0, true)
	var side: ShaderMaterial = material(String(def.get("wall", tileset.wall)), MAP_SIDE, 1, 0.0, true)
	_quad(top, [Vector3(-0.5, 1, -0.5), Vector3(0.5, 1, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)],
		_uv_rect(0, 0, 1, sqrt(2.0)))
	for x: float in [-0.5, 0.5]:
		var st: SurfaceTool = _surface(side)
		for p: Vector3 in [Vector3(x, 0, 0.5), Vector3(x, 1, -0.5), Vector3(x, 0, -0.5)]:
			st.set_color(Color.WHITE)
			st.set_normal(Vector3(signf(x), 0, 0))
			st.set_uv(Vector2.ZERO)
			st.add_vertex(p)
	_quad(side, [Vector3(0.5, 1, -0.5), Vector3(-0.5, 1, -0.5), Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5)],
		_uv_rect(0, 0, 1, 1))
	return _commit()


func sprite_object(def: Dictionary) -> ArrayMesh:
	var tex: Texture2D = tileset.texture(def.sprite)
	var tw: float = tex.get_width() / UNIT
	var th: float = tex.get_height() / UNIT
	var h: float = object_height(def)
	var m: ShaderMaterial = material(def.sprite, MAP_UV, 1, 0.0, true)
	if def.form == "block":
		_sides(m, 0.0, h, -0.02, h)
		_top(material(def.top, MAP_UV, 1, 0.0, true), h)
		return _commit()
	var w: float = tw * h / th
	_quad(m, [Vector3(-w / 2, h, 0), Vector3(w / 2, h, 0), Vector3(w / 2, 0, 0), Vector3(-w / 2, 0, 0)],
		_uv_rect(0, 0, tw, th))
	if def.form == "cross":
		_quad(m, [Vector3(0, h, w / 2), Vector3(0, h, -w / 2), Vector3(0, 0, -w / 2), Vector3(0, 0, w / 2)],
			_uv_rect(0, 0, tw, th))
	return _commit()


func object_height(def: Dictionary) -> float:
	return float(def.get("height", tileset.texture(def.sprite).get_height())) / UNIT


func _top_material(def: Dictionary) -> ShaderMaterial:
	return material(def.top, MAP_TOP, int(def.get("frames", 1)), float(def.get("fps", 0.0)))


func _layer_material(layer: Array) -> ShaderMaterial:
	return material(layer[0], MAP_TOP, int(layer[2]) if layer.size() > 2 else 1, float(layer[3]) if layer.size() > 3 else 0.0)


func _surface(m: Material) -> SurfaceTool:
	if not _surfaces.has(m):
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[m] = st
	return _surfaces[m]


func _commit() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	for m: Material in _surfaces:
		var st: SurfaceTool = _surfaces[m]
		st.set_material(m)
		st.commit(mesh)
	_surfaces.clear()
	return mesh


func _uv_rect(x0: float, y0: float, x1: float, y1: float) -> Array[Vector2]:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


func _quad(m: Material, p: Array[Vector3], uv: Array[Vector2]) -> void:
	var st: SurfaceTool = _surface(m)
	var n: Vector3 = (p[3] - p[0]).cross(p[1] - p[0]).normalized()
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(Color.WHITE)
		st.set_normal(n)
		st.set_uv(uv[i])
		st.add_vertex(p[i])


func _top(m: Material, y: float, uv: Array[Vector2] = _uv_rect(0, 0, 1, 1)) -> void:
	_quad(m, [Vector3(-0.5, y, -0.5), Vector3(0.5, y, -0.5), Vector3(0.5, y, 0.5), Vector3(-0.5, y, 0.5)], uv)


func _sides(m: Material, y0: float, y1: float, out: float = 0.0, rows: float = -1.0) -> void:
	var h: float = 0.5 + out
	var uv: Array[Vector2] = _uv_rect(0, 0, 1, rows if rows > 0.0 else y1 - y0)
	_quad(m, [Vector3(-h, y1, h), Vector3(h, y1, h), Vector3(h, y0, h), Vector3(-h, y0, h)], uv)
	_quad(m, [Vector3(h, y1, -h), Vector3(-h, y1, -h), Vector3(-h, y0, -h), Vector3(h, y0, -h)], uv)
	_quad(m, [Vector3(-h, y1, -h), Vector3(-h, y1, h), Vector3(-h, y0, h), Vector3(-h, y0, -h)], uv)
	_quad(m, [Vector3(h, y1, h), Vector3(h, y1, -h), Vector3(h, y0, -h), Vector3(h, y0, h)], uv)


func _fan(m: Material, contour: Array[Vector3], lift: float) -> void:
	for i: int in range(1, contour.size() - 1):
		_tri(m, [contour[0], contour[i], contour[i + 1]], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Vector3.UP, lift)


func _strip(png: String, ta: Vector3, tb: Vector3, ba: Vector3, bb: Vector3, along_x: bool, out: Vector3) -> void:
	if png.is_empty():
		return
	var rows: float = tileset.texture(png).get_height() - 0.01
	var m: ShaderMaterial = material(png, MAP_UV)
	var u: Array[float] = []
	for v: Vector3 in [ta, tb, ba, bb]:
		u.append(v.x if along_x else v.z)
	var want: Vector3 = out.normalized() + Vector3.UP
	_tri(m, [ta, tb, bb], [Vector2(u[0], 0), Vector2(u[1], 0), Vector2(u[3], rows)], want, 0.0)
	_tri(m, [ta, bb, ba], [Vector2(u[0], 0), Vector2(u[3], rows), Vector2(u[2], rows)], want, 0.0)


func _tri(m: Material, units: Array[Vector3], texels: Array[Vector2], want: Vector3, lift: float) -> void:
	var p: Array[Vector3] = []
	for v: Vector3 in units:
		p.append(Vector3(v.x / UNIT - 0.5, (v.y + lift) / UNIT, v.z / UNIT - 0.5))
	var uv: Array[Vector2] = []
	for t: Vector2 in texels:
		uv.append(t / UNIT)
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length() < 0.000001:
		return
	if n.dot(want) < 0.0:
		p = [p[0], p[2], p[1]]
		uv = [uv[0], uv[2], uv[1]]
		n = -n
	var st: SurfaceTool = _surface(m)
	for i: int in 3:
		st.set_color(Color.WHITE)
		st.set_normal(n.normalized())
		st.set_uv(uv[i])
		st.add_vertex(p[i])
