class_name TPondWater3D
extends RefCounted
## Pond water for 3D maps, after NoomEngine's native water: the pond cells are still painted as tiles, but
## their surface and their shore are one mesh with a shader. The shore is round: the water is the area at
## least `radius` from points that are radius + BANK away from land, a dirt bank climbs from the water to
## the ground, and the corners left between the bank and the land cells are filled with grass at ground
## level. Each pond cell is PARTS × PARTS quads; the vertex color carries how close land is (red) and the
## signed distance to the shoreline (green), which the shader turns into waves, foam, bank and grass.
## Distances are in DS units (16 per cell).

const UNIT: float = 16.0
const SHORE: float = 1.5
const LIFT: float = 0.05
const PARTS: int = 4
const RADIUS: float = 10.0
const BANK: float = 8.0
const SHADER: Shader = preload("res://addons/tessera_runtime/maps/t_pond_water_3d.gdshader")


static func mesh(water: Dictionary[Vector2i, Vector2], radius: float) -> ArrayMesh:
	var v: PackedVector3Array = PackedVector3Array()
	var col: PackedColorArray = PackedColorArray()
	var land: Dictionary[Vector2i, float] = {}
	var shore: Dictionary[Vector2i, float] = {}
	var step: float = UNIT / PARTS
	var reach: float = (radius + BANK) * 2.0
	var quad: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(1, 1), Vector2i.ZERO, Vector2i(1, 1), Vector2i(0, 1)]
	for c: Vector2i in water:
		var y: float = water[c].x + LIFT / UNIT
		var rise: float = water[c].y
		for sz: int in PARTS:
			for sx: int in PARTS:
				for o: Vector2i in quad:
					var m: Vector2i = Vector2i(c.x * PARTS + sx, c.y * PARTS + sz) + o
					var inside: float = _to_shore(water, m, radius, land, shore)
					v.append(Vector3(m.x * step / UNIT, y + rise * clampf(-inside / BANK, 0.0, 1.0), m.y * step / UNIT))
					var near: float = 1.0 - clampf(_to_land(water, m, reach, land) / (SHORE * UNIT), 0.0, 1.0)
					col.append(Color(near, clampf(inside / radius * 0.5 + 0.5, 0.0, 1.0), 0.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = col
	var out: ArrayMesh = ArrayMesh.new()
	if not v.is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func material(ground: Texture2D, radius: float) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("bank", BANK)
	if ground != null:
		mat.set_shader_parameter("ground", ground)
		mat.set_shader_parameter("ground_size", Vector2(ground.get_size()))
	return mat


static func _to_land(water: Dictionary[Vector2i, Vector2], m: Vector2i, reach: float, cache: Dictionary[Vector2i, float]) -> float:
	if cache.has(m):
		return cache[m]
	var pos: Vector2 = Vector2(m) / float(PARTS)
	var base: Vector2i = Vector2i(floori(pos.x), floori(pos.y))
	var span: int = ceili(reach / UNIT) + 1
	var best: float = reach
	for dz: int in range(-span, span + 1):
		for dx: int in range(-span, span + 1):
			var c: Vector2i = base + Vector2i(dx, dz)
			if water.has(c):
				continue
			var closest: Vector2 = Vector2(clampf(pos.x, c.x, c.x + 1.0), clampf(pos.y, c.y, c.y + 1.0))
			best = minf(best, pos.distance_to(closest) * UNIT)
	cache[m] = best
	return best


static func _to_shore(water: Dictionary[Vector2i, Vector2], m: Vector2i, radius: float, land: Dictionary[Vector2i, float],
		cache: Dictionary[Vector2i, float]) -> float:
	if cache.has(m):
		return cache[m]
	var step: float = UNIT / PARTS
	var deep: float = radius + BANK
	var reach: float = deep * 2.0
	var d: float = _to_land(water, m, reach, land)
	var value: float = d - BANK
	if d < deep:
		var n: int = ceili(deep * 3.0 / step)
		var best: float = INF
		for dz: int in range(-n, n + 1):
			for dx: int in range(-n, n + 1):
				var far: float = Vector2(dx, dz).length() * step
				if far >= best:
					continue
				if _to_land(water, m + Vector2i(dx, dz), reach, land) >= deep - 0.01:
					best = far
		if best < INF:
			value = radius - best
	cache[m] = value
	return value
