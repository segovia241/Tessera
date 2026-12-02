class_name TWaterView
extends Node2D
## The look of a map's water over its tiles: moving light (`water_surface.gdshader`) and the
## characters' reflections (`water_reflection.gdshader`), as B2W2 shows them on its water. It is a
## child of the map's lowest drawn layer that has the water tiles, so it is drawn over them and under
## the layers above (shore edges, bridges, rocks) and the characters. The water cells come from the
## map's grid (`TMapGrid.is_water`), one pixel each in a mask texture; a map with no water gets no
## view. The tiles are never changed: turned off (`SETTING`, or a material's strengths at 0) the map
## is drawn as before. `attach` is called by `TesseraMap.build` and for the maps drawn beside it
## (`TMapNeighbors`, light only; a neighbour's view is given the map when the player crosses into it).
##
## What each cell is comes from its behavior, painted in the map editor's Collision tab: `water` is
## water; `water_edge` is water drawn as an edge; `shore` is land the water laps at. Water next to a
## cell that is not water is an edge without being marked. On an edge only the pixels that look like
## water move (`water_surface.gdshader`), so the shore's own art stays as it is.
@warning_ignore_start("integer_division")

## Project setting that turns the water's look on (true when unset).
const SETTING: String = "tessera/effects/water"
const SURFACE_SHADER: Shader = preload("res://addons/tessera_runtime/effects/water/water_surface.gdshader")
const REFLECTION_SHADER: Shader = preload("res://addons/tessera_runtime/effects/water/water_reflection.gdshader")
const NODE_NAME: String = "TWaterView"
const NOISE_SIZE: int = 64
## A layer cut in pieces keeps its layer's name here (`TMapStream.cut`).
const CUT_META: StringName = &"cut_of"
## How many cells under a character its reflection can reach.
const REFLECTION_CELLS: int = 2

static var _noise: ImageTexture = null
static var _white: ImageTexture = null
## The views of the maps kept drawn (`TMapStream`), by map path.
static var _by_path: Dictionary[String, TWaterView] = {}

var grid: TMapGrid
## The map whose characters are reflected (null: light only).
var map: TesseraMap:
	set(value):
		map = value
		set_process(value != null)
var surface: Sprite2D
var surface_material: ShaderMaterial
var reflection_material: ShaderMaterial
var mask: ImageTexture
## The plain colour of the water tiles (the most used one of an open water tile); clear when it
## could not be read, and then no calm patches are drawn.
var water_color: Color = Color(0, 0, 0, 0)
var _reflections: Dictionary[TesseraActor, Sprite2D] = {}
var _holder: Node2D
var _origin: Vector2 = Vector2.INF


static func project_enabled() -> bool:
	return bool(ProjectSettings.get_setting(SETTING, true))


## Gives the water of `grid` its look on `layers` (a map's drawn layers, in drawing order): the view
## becomes a child of the last piece of the lowest layer with a tile on water. `p_map` gives the
## characters to reflect. Returns the view, null when there is no water, it is turned off or the
## layers already have one.
static func attach(layers: Array[TileMapLayer], p_grid: TMapGrid, p_map: TesseraMap = null, path: String = "") -> TWaterView:
	if p_grid == null or not project_enabled():
		return null
	var first: Vector2i = first_water_cell(p_grid)
	if not is_drawn(p_grid, first):
		return null
	var target: TileMapLayer = null
	var base: String = ""
	for layer: TileMapLayer in layers:
		if layer.z_index > 0 or layer.is_in_group(TesseraMap.DATA_GROUP) or layer.name == TesseraMap.COLLISION_LAYER_NAME or layer.name == TesseraMap.BEHAVIOR_LAYER_NAME:
			continue
		var layer_base: String = str(layer.get_meta(CUT_META, layer.name))
		if base.is_empty() and _has_water_tile(layer, p_grid):
			base = layer_base
		if not base.is_empty() and layer_base == base:
			target = layer
	if target == null:
		return null
	for layer: TileMapLayer in layers:
		if layer.has_node(NODE_NAME):
			return null
	var view: TWaterView = TWaterView.new()
	view.name = NODE_NAME
	view.grid = p_grid
	for layer: TileMapLayer in layers:
		if str(layer.get_meta(CUT_META, layer.name)) == base and view.water_color.a == 0.0:
			view.water_color = tile_color(layer, p_grid)
	view.map = p_map
	view._build()
	target.add_child(view, false, Node.INTERNAL_MODE_BACK)
	if not path.is_empty():
		_by_path[path] = view
	return view


## The view of a map kept drawn (`path` given to `attach`), null when it has none.
static func of(path: String) -> TWaterView:
	var view: TWaterView = _by_path.get(path)
	if view != null and not is_instance_valid(view):
		_by_path.erase(path)
		return null
	return view


## The first cell of a grid the water is drawn on, (-1, -1) when it has none (check with `is_drawn`).
static func first_water_cell(p_grid: TMapGrid) -> Vector2i:
	var rect: Rect2i = p_grid.rect
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if is_drawn(p_grid, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


static func _has_water_tile(layer: TileMapLayer, p_grid: TMapGrid) -> bool:
	for cell: Vector2i in layer.get_used_cells():
		if is_drawn(p_grid, cell):
			return true
	return false


## The most used colour of the tile `layer` has on an open water cell (water on its four sides),
## clear when the layer has none or its picture cannot be read.
static func tile_color(layer: TileMapLayer, p_grid: TMapGrid) -> Color:
	if layer.tile_set == null:
		return Color(0, 0, 0, 0)
	for cell: Vector2i in layer.get_used_cells():
		if not p_grid.is_water(cell) or is_edge(p_grid, cell):
			continue
		var source: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if source == null or source.texture == null:
			return Color(0, 0, 0, 0)
		var sheet: Image = source.texture.get_image()
		if sheet == null:
			return Color(0, 0, 0, 0)
		var region: Rect2i = source.get_tile_texture_region(layer.get_cell_atlas_coords(cell))
		var counts: Dictionary[Color, int] = {}
		var best: Color = Color(0, 0, 0, 0)
		for y: int in range(region.position.y, region.end.y):
			for x: int in range(region.position.x, region.end.x):
				var colour: Color = sheet.get_pixel(x, y)
				if colour.a < 1.0:
					continue
				counts[colour] = counts.get(colour, 0) + 1
				if best.a == 0.0 or counts[colour] > counts[best]:
					best = colour
		return best
	return Color(0, 0, 0, 0)


## Whether the water is drawn on a cell: water, or land the water laps at (`TBehavior.SHORE`).
static func is_drawn(p_grid: TMapGrid, cell: Vector2i) -> bool:
	return (p_grid.behavior_flags_at(cell) & (TBehavior.F_WATER | TBehavior.F_SHORE)) != 0


## Whether a cell is an edge of the water: marked so (`TBehavior.WATER_EDGE`, `SHORE`), or water with
## a cell that is not water on any of its eight sides (past the map's end counts as water).
static func is_edge(p_grid: TMapGrid, cell: Vector2i) -> bool:
	if p_grid.behavior_flags_at(cell) & TBehavior.F_SHORE:
		return true
	if not p_grid.is_water(cell):
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var other: Vector2i = cell + Vector2i(dx, dy)
			if p_grid.is_inside(other) and not p_grid.is_water(other):
				return true
	return false


## The mask of a grid's water, one pixel per cell: red where the water is drawn, green where the cell
## is an edge of it, blue where it is water (what reflects).
static func mask_image(p_grid: TMapGrid) -> Image:
	var rect: Rect2i = p_grid.rect
	var image: Image = Image.create_empty(maxi(1, rect.size.x), maxi(1, rect.size.y), false, Image.FORMAT_RGB8)
	for y: int in rect.size.y:
		for x: int in rect.size.x:
			var cell: Vector2i = rect.position + Vector2i(x, y)
			if is_drawn(p_grid, cell):
				image.set_pixel(x, y, Color(1.0, 1.0 if is_edge(p_grid, cell) else 0.0, 1.0 if p_grid.is_water(cell) else 0.0))
	return image


## Tileable noise for the light: red a fine one, green a coarse one. Made once.
static func noise_texture() -> ImageTexture:
	if _noise != null:
		return _noise
	var image: Image = Image.create_empty(NOISE_SIZE, NOISE_SIZE, false, Image.FORMAT_RGB8)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1996
	var lattices: Array[PackedFloat32Array] = []
	var counts: PackedInt32Array = PackedInt32Array([8, 4])
	for count: int in counts:
		var values: PackedFloat32Array = PackedFloat32Array()
		for i: int in count * count:
			values.append(random.randf())
		lattices.append(values)
	for y: int in NOISE_SIZE:
		for x: int in NOISE_SIZE:
			var channels: PackedFloat32Array = PackedFloat32Array()
			for i: int in counts.size():
				var count: int = counts[i]
				var fx: float = float(x) * count / NOISE_SIZE
				var fy: float = float(y) * count / NOISE_SIZE
				var x0: int = int(fx) % count
				var y0: int = int(fy) % count
				var x1: int = (x0 + 1) % count
				var y1: int = (y0 + 1) % count
				var tx: float = smoothstep(0.0, 1.0, fx - floorf(fx))
				var ty: float = smoothstep(0.0, 1.0, fy - floorf(fy))
				var top: float = lerpf(lattices[i][y0 * count + x0], lattices[i][y0 * count + x1], tx)
				var bottom: float = lerpf(lattices[i][y1 * count + x0], lattices[i][y1 * count + x1], tx)
				channels.append(lerpf(top, bottom, ty))
			image.set_pixel(x, y, Color(channels[0], channels[1], 0.0))
	_noise = ImageTexture.create_from_image(image)
	return _noise


func _build() -> void:
	var rect: Rect2i = grid.rect
	var tile: int = grid.tile_size
	mask = ImageTexture.create_from_image(mask_image(grid))
	if _white == null:
		var pixel: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		pixel.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(pixel)
	_holder = Node2D.new()
	_holder.name = "Reflections"
	add_child(_holder)
	surface_material = ShaderMaterial.new()
	surface_material.shader = SURFACE_SHADER
	surface_material.set_shader_parameter(&"mask", mask)
	surface_material.set_shader_parameter(&"noise", noise_texture())
	surface_material.set_shader_parameter(&"cells", Vector2(rect.size))
	surface_material.set_shader_parameter(&"tile", float(tile))
	surface_material.set_shader_parameter(&"water_color", water_color)
	var copy: BackBufferCopy = BackBufferCopy.new()
	copy.name = "Drawn"
	copy.copy_mode = BackBufferCopy.COPY_MODE_RECT
	copy.rect = Rect2(Vector2(rect.position * tile), Vector2(rect.size * tile))
	add_child(copy)
	surface = Sprite2D.new()
	surface.name = "Surface"
	surface.texture = _white
	surface.centered = false
	surface.position = Vector2(rect.position * tile)
	surface.scale = Vector2(rect.size * tile)
	surface.material = surface_material
	add_child(surface)
	reflection_material = ShaderMaterial.new()
	reflection_material.shader = REFLECTION_SHADER
	reflection_material.set_shader_parameter(&"mask", mask)
	reflection_material.set_shader_parameter(&"cells", Vector2(rect.size))
	reflection_material.set_shader_parameter(&"tile", float(tile))
	set_process(map != null)


func _ready() -> void:
	set_process(map != null)


func _exit_tree() -> void:
	for path: String in _by_path.keys():
		if _by_path[path] == self:
			_by_path.erase(path)


func _process(_delta: float) -> void:
	if map == null or not is_instance_valid(map):
		for node: TesseraActor in _reflections.keys():
			_reflections[node].queue_free()
		_reflections.clear()
		set_process(false)
		return
	var origin: Vector2 = to_global(Vector2(grid.rect.position * grid.tile_size))
	if origin != _origin:
		_origin = origin
		reflection_material.set_shader_parameter(&"mask_origin", origin)
	var seen: Dictionary[TesseraActor, bool] = {}
	for node: TesseraActor in map.actor_nodes():
		seen[node] = true
		_reflect(node)
	for node: TesseraActor in _reflections.keys():
		if not seen.has(node):
			_reflections[node].queue_free()
			_reflections.erase(node)


## Whether a character standing at `cell` has water right under it to be reflected on.
func reflects_at(cell: Vector2i) -> bool:
	for down: int in range(1, REFLECTION_CELLS + 1):
		if grid.is_water(cell + Vector2i(0, down)):
			return true
	return false


## The reflection drawn for a character, null when it has none now.
func reflection_of(node: TesseraActor) -> Sprite2D:
	var mirror: Sprite2D = _reflections.get(node)
	return mirror if mirror != null and mirror.visible else null


func _reflect(node: TesseraActor) -> void:
	var body: Sprite2D = node.body_sprite()
	var cell: Vector2i = grid.pixel_to_cell(Vector2i(map.to_local(node.global_position)) - Vector2i(0, 1))
	var wanted: bool = body != null and body.texture != null and node.is_visible_in_tree() and body.visible \
		and node.actor != null and not node.actor.swimming and not node.is_riding() and (reflects_at(cell) or reflects_at(cell - Vector2i(0, 1)))
	var mirror: Sprite2D = _reflections.get(node)
	if not wanted:
		if mirror != null:
			mirror.visible = false
		return
	if mirror == null:
		mirror = Sprite2D.new()
		mirror.centered = false
		mirror.flip_v = true
		mirror.material = reflection_material
		_holder.add_child(mirror)
		_reflections[node] = mirror
	mirror.visible = true
	mirror.texture = body.texture
	mirror.hframes = body.hframes
	mirror.vframes = body.vframes
	mirror.frame = body.frame
	mirror.flip_h = body.flip_h
	mirror.modulate = node.modulate * body.modulate
	var height: float = float(body.texture.get_height()) / float(maxi(1, body.vframes))
	mirror.global_position = node.global_position + Vector2(body.position.x, -(body.position.y + height))
