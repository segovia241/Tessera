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
const LAVA_SHADER: Shader = preload("res://addons/tessera_runtime/effects/water/lava_surface.gdshader")
const NODE_NAME: String = "TWaterView"
const LAVA_NODE_NAME: String = "TLavaView"
const NOISE_SIZE: int = 128
## The shadow a surfing character casts on the water.
const SURF_SHADOW_COLOR: Color = Color(0.02, 0.1, 0.35, 0.45)
## A layer cut in pieces keeps its layer's name here (`TMapStream.cut`).
const CUT_META: StringName = &"cut_of"
## How many cells under a character its reflection can reach.
const REFLECTION_CELLS: int = 2

## How much wider than the character's own shadow on land its shadow on the water is while it surfs.
## B2W2 keeps the actor's own shadow under the surfing Pokémon (`fldeff_shadow.c`: a 16x16
## billboard, not hidden while surfing): 1.0. It was 2.4, an oval wider than the mount.
static var surf_shadow_scale: float = 1.0
## How many of an open water tile's colours the surface knows (`water_surface.gdshader`).
const MAX_TILE_COLORS: int = 8

static var _noise: ImageTexture = null
static var _white: ImageTexture = null
## The views of the maps kept drawn (`TMapStream`), by map path.
static var _by_path: Dictionary[String, TWaterView] = {}

var grid: TMapGrid
## What the view draws: `TBehavior.F_WATER` water, `TBehavior.F_LAVA` lava.
var liquid: int = TBehavior.F_WATER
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
## Every colour of an open water tile (`tile_colors`), at most `MAX_TILE_COLORS`.
var water_colors: PackedColorArray = PackedColorArray()
var _reflections: Dictionary[TesseraActor, Sprite2D] = {}
var _surf_shadows: Dictionary[TesseraActor, Sprite2D] = {}
var _holder: Node2D
## The picture drawn so far, read by the surface at its edges. The whole screen: a copy of the map's
## rectangle alone leaves parts of the screen out when the map is larger than it, and the edges
## there read black (dark squares around piers and banks). Taken only while the map is in view.
var _copy: BackBufferCopy
var _origin: Vector2 = Vector2.INF


static func project_enabled() -> bool:
	return bool(ProjectSettings.get_setting(SETTING, true))


## Gives the water and the lava of `grid` their surfaces on `layers` (a map's drawn layers, in
## drawing order): each view becomes a child of the last piece of the lowest layer with a tile on its
## liquid. `p_map` gives the characters to reflect on the water. Returns the water's view, null when
## there is no water, it is turned off or the layers already have one.
static func attach(layers: Array[TileMapLayer], p_grid: TMapGrid, p_map: TesseraMap = null, path: String = "") -> TWaterView:
	if p_grid == null or not project_enabled():
		return null
	_attach_liquid(layers, p_grid, null, "", TBehavior.F_LAVA)
	return _attach_liquid(layers, p_grid, p_map, path, TBehavior.F_WATER)


static func _attach_liquid(layers: Array[TileMapLayer], p_grid: TMapGrid, p_map: TesseraMap, path: String, p_liquid: int) -> TWaterView:
	var first: Vector2i = first_water_cell(p_grid, p_liquid)
	if not is_drawn(p_grid, first, p_liquid):
		return null
	var node_name: String = NODE_NAME if p_liquid == TBehavior.F_WATER else LAVA_NODE_NAME
	var drawn_layers: Array[TileMapLayer] = []
	for layer: TileMapLayer in layers:
		if layer.z_index > 0 or layer.is_in_group(TesseraMap.DATA_GROUP) or layer.name == TesseraMap.COLLISION_LAYER_NAME or layer.name == TesseraMap.BEHAVIOR_LAYER_NAME:
			continue
		drawn_layers.append(layer)
	var base: String = ""
	for layer: TileMapLayer in drawn_layers:
		if _has_water_tile(layer, p_grid, p_liquid):
			base = str(layer.get_meta(CUT_META, layer.name))
			break
	if base.is_empty():
		return null
	var colours: PackedColorArray = PackedColorArray()
	for layer: TileMapLayer in drawn_layers:
		if str(layer.get_meta(CUT_META, layer.name)) == base and colours.is_empty():
			colours = tile_colors(layer, p_grid, p_liquid)
	var top: String = top_layer(drawn_layers, base, p_grid, colours, p_liquid)
	var target: TileMapLayer = null
	for layer: TileMapLayer in drawn_layers:
		if str(layer.get_meta(CUT_META, layer.name)) == top:
			target = layer
	for layer: TileMapLayer in layers:
		if layer.has_node(node_name):
			return null
	var view: TWaterView = TWaterView.new()
	view.name = node_name
	view.grid = p_grid
	view.liquid = p_liquid
	view.water_colors = colours
	view.water_color = colours[0] if not colours.is_empty() else Color(0, 0, 0, 0)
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
static func first_water_cell(p_grid: TMapGrid, p_liquid: int = TBehavior.F_WATER) -> Vector2i:
	var rect: Rect2i = p_grid.rect
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if is_drawn(p_grid, Vector2i(x, y), p_liquid):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## The layer (its name before `TMapStream` cut it) the surface is drawn over: the lowest one with a
## tile on the liquid (`base`), or a later one whose tiles on the liquid's edges draw water too (a
## beach's tiles laid over the water, whose water would stay the tiles' own above the surface), up to
## the first layer with a tile on open water (a rock or a log on the water stays above it). Without
## the water's colours (`colours` empty), `base`.
static func top_layer(drawn_layers: Array[TileMapLayer], base: String, p_grid: TMapGrid, colours: PackedColorArray, p_liquid: int = TBehavior.F_WATER) -> String:
	var top: String = base
	if colours.is_empty():
		return top
	var passed: bool = false
	var sheets: Dictionary[Texture2D, Image] = {}
	var names: Array[String] = []
	var by_name: Dictionary[String, Array] = {}
	for layer: TileMapLayer in drawn_layers:
		var layer_base: String = str(layer.get_meta(CUT_META, layer.name))
		if not by_name.has(layer_base):
			names.append(layer_base)
			by_name[layer_base] = []
		by_name[layer_base].append(layer)
	for layer_name: String in names:
		if layer_name == base:
			passed = true
			continue
		if not passed:
			continue
		var draws_water: bool = false
		for piece: TileMapLayer in by_name[layer_name]:
			for cell: Vector2i in piece.get_used_cells():
				if not is_drawn(p_grid, cell, p_liquid):
					continue
				if not is_edge(p_grid, cell, p_liquid):
					return top
				draws_water = draws_water or _tile_has_colours(piece, cell, colours, sheets)
		if draws_water:
			top = layer_name
	return top


## Whether the tile of `layer` at `cell` has a pixel of one of `colours` (`sheets` keeps the pictures
## read).
static func _tile_has_colours(layer: TileMapLayer, cell: Vector2i, colours: PackedColorArray, sheets: Dictionary[Texture2D, Image]) -> bool:
	if layer.tile_set == null:
		return false
	var source: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
	if source == null or source.texture == null:
		return false
	if not sheets.has(source.texture):
		sheets[source.texture] = source.texture.get_image()
	var sheet: Image = sheets[source.texture]
	if sheet == null:
		return false
	var region: Rect2i = source.get_tile_texture_region(layer.get_cell_atlas_coords(cell))
	for y: int in range(region.position.y, region.end.y):
		for x: int in range(region.position.x, region.end.x):
			if colours.has(sheet.get_pixel(x, y)):
				return true
	return false


static func _has_water_tile(layer: TileMapLayer, p_grid: TMapGrid, p_liquid: int = TBehavior.F_WATER) -> bool:
	for cell: Vector2i in layer.get_used_cells():
		if is_drawn(p_grid, cell, p_liquid):
			return true
	return false


## The most used colour of the tile `layer` has on an open water cell (water on its four sides),
## clear when the layer has none or its picture cannot be read.
static func tile_color(layer: TileMapLayer, p_grid: TMapGrid, p_liquid: int = TBehavior.F_WATER) -> Color:
	var colours: PackedColorArray = tile_colors(layer, p_grid, p_liquid)
	return colours[0] if not colours.is_empty() else Color(0, 0, 0, 0)


## The colours of the tile `layer` has on an open water cell, the most used first (at most
## `MAX_TILE_COLORS`); empty when the layer has none or its picture cannot be read. An edge cell's
## pixels of any of them are water (a tile's waves are not its plain colour).
static func tile_colors(layer: TileMapLayer, p_grid: TMapGrid, p_liquid: int = TBehavior.F_WATER) -> PackedColorArray:
	if layer.tile_set == null:
		return PackedColorArray()
	for cell: Vector2i in layer.get_used_cells():
		if (p_grid.behavior_flags_at(cell) & p_liquid) == 0 or is_edge(p_grid, cell, p_liquid):
			continue
		var source: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(cell)) as TileSetAtlasSource
		if source == null or source.texture == null:
			return PackedColorArray()
		var sheet: Image = source.texture.get_image()
		if sheet == null:
			return PackedColorArray()
		return colors_in(sheet, source.get_tile_texture_region(layer.get_cell_atlas_coords(cell)))
	return PackedColorArray()


## The opaque colours of a tile's `region` of `sheet`, the most used first, at most `MAX_TILE_COLORS`.
static func colors_in(sheet: Image, region: Rect2i) -> PackedColorArray:
	var counts: Dictionary[Color, int] = {}
	for y: int in range(region.position.y, region.end.y):
		for x: int in range(region.position.x, region.end.x):
			var colour: Color = sheet.get_pixel(x, y)
			if colour.a < 1.0:
				continue
			counts[colour] = counts.get(colour, 0) + 1
	var ordered: Array[Color] = []
	ordered.assign(counts.keys())
	ordered.sort_custom(func(a: Color, b: Color) -> bool: return counts[a] > counts[b])
	var colours: PackedColorArray = PackedColorArray()
	for colour: Color in ordered.slice(0, MAX_TILE_COLORS):
		colours.append(colour)
	return colours


## Gives a water surface's material the tile's colours (`water_color` the most used, `water_colors`
## all of them).
static func set_tile_colors(p_material: ShaderMaterial, colours: PackedColorArray) -> void:
	p_material.set_shader_parameter(&"water_color", colours[0] if not colours.is_empty() else Color(0, 0, 0, 0))
	var padded: PackedColorArray = colours.duplicate()
	padded.resize(MAX_TILE_COLORS)
	p_material.set_shader_parameter(&"water_colors", padded)
	p_material.set_shader_parameter(&"water_color_count", colours.size())


## Whether a liquid (`TBehavior.F_WATER`, `F_LAVA`) is drawn on a cell: the liquid itself or, for
## water, land the water laps at (`TBehavior.SHORE`). Water that carries a swimmer (a waterfall,
## `TBehavior.F_FORCE`) keeps its own tiles.
static func is_drawn(p_grid: TMapGrid, cell: Vector2i, p_liquid: int = TBehavior.F_WATER) -> bool:
	var flags: int = p_grid.behavior_flags_at(cell)
	if flags & TBehavior.F_FORCE:
		return false
	if flags & p_liquid:
		return true
	return p_liquid == TBehavior.F_WATER and (flags & TBehavior.F_SHORE) != 0 and (flags & TBehavior.F_LAVA) == 0


## Whether a cell is an edge of the liquid: marked so (`TBehavior.WATER_EDGE`, `SHORE`, `LAVA_EDGE`),
## or the liquid with a cell that is not it on any of its eight sides (past the map's end counts as
## the liquid).
static func is_edge(p_grid: TMapGrid, cell: Vector2i, p_liquid: int = TBehavior.F_WATER) -> bool:
	if not is_drawn(p_grid, cell, p_liquid):
		return false
	var flags: int = p_grid.behavior_flags_at(cell)
	if flags & TBehavior.F_SHORE:
		return true
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var other: Vector2i = cell + Vector2i(dx, dy)
			if p_grid.is_inside(other) and (p_grid.behavior_flags_at(other) & p_liquid) == 0:
				return true
	return false


## The mask of a grid's liquid, one pixel per cell: red where it is drawn, green where the cell is an
## edge of it, blue where it is the liquid itself (on water, what reflects).
static func mask_image(p_grid: TMapGrid, p_liquid: int = TBehavior.F_WATER) -> Image:
	var rect: Rect2i = p_grid.rect
	var image: Image = Image.create_empty(maxi(1, rect.size.x), maxi(1, rect.size.y), false, Image.FORMAT_RGB8)
	for y: int in rect.size.y:
		for x: int in rect.size.x:
			var cell: Vector2i = rect.position + Vector2i(x, y)
			if is_drawn(p_grid, cell, p_liquid):
				image.set_pixel(x, y, Color(1.0, 1.0 if is_edge(p_grid, cell, p_liquid) else 0.0, 1.0 if p_grid.behavior_flags_at(cell) & p_liquid else 0.0))
	return image


## Tileable noise for the surfaces, made once: in red and in green two fields of soft shapes, each
## the sum of three sizes of value noise (red finer than green), so no grid shows.
static func noise_texture() -> ImageTexture:
	if _noise != null:
		return _noise
	var image: Image = Image.create_empty(NOISE_SIZE, NOISE_SIZE, false, Image.FORMAT_RGB8)
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1996
	var counts: Array[PackedInt32Array] = [PackedInt32Array([8, 16, 32]), PackedInt32Array([4, 8, 16])]
	var weights: PackedFloat32Array = PackedFloat32Array([0.74, 0.19, 0.07])
	var lattices: Array[Array] = []
	for channel: PackedInt32Array in counts:
		var octaves: Array[PackedFloat32Array] = []
		for count: int in channel:
			var values: PackedFloat32Array = PackedFloat32Array()
			for i: int in count * count:
				values.append(random.randf())
			octaves.append(values)
		lattices.append(octaves)
	for y: int in NOISE_SIZE:
		for x: int in NOISE_SIZE:
			var channels: PackedFloat32Array = PackedFloat32Array()
			for c: int in counts.size():
				var total: float = 0.0
				for o: int in counts[c].size():
					var count: int = counts[c][o]
					var values: PackedFloat32Array = lattices[c][o]
					var fx: float = float(x) * count / NOISE_SIZE
					var fy: float = float(y) * count / NOISE_SIZE
					var x0: int = int(fx) % count
					var y0: int = int(fy) % count
					var x1: int = (x0 + 1) % count
					var y1: int = (y0 + 1) % count
					var tx: float = smoothstep(0.0, 1.0, fx - floorf(fx))
					var ty: float = smoothstep(0.0, 1.0, fy - floorf(fy))
					var top: float = lerpf(values[y0 * count + x0], values[y0 * count + x1], tx)
					var bottom: float = lerpf(values[y1 * count + x0], values[y1 * count + x1], tx)
					total += lerpf(top, bottom, ty) * weights[o]
				channels.append(total)
			image.set_pixel(x, y, Color(channels[0], channels[1], 0.0))
	_noise = ImageTexture.create_from_image(image)
	return _noise


func _build() -> void:
	var rect: Rect2i = grid.rect
	var tile: int = grid.tile_size
	mask = ImageTexture.create_from_image(mask_image(grid, liquid))
	if _white == null:
		var pixel: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		pixel.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(pixel)
	surface_material = ShaderMaterial.new()
	surface_material.shader = SURFACE_SHADER if liquid == TBehavior.F_WATER else LAVA_SHADER
	surface_material.set_shader_parameter(&"mask", mask)
	surface_material.set_shader_parameter(&"noise", noise_texture())
	surface_material.set_shader_parameter(&"cells", Vector2(rect.size))
	surface_material.set_shader_parameter(&"tile", float(tile))
	if liquid == TBehavior.F_WATER:
		set_tile_colors(surface_material, water_colors)
	else:
		surface_material.set_shader_parameter(&"liquid_color", water_color)
	_copy = BackBufferCopy.new()
	_copy.name = "Drawn"
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_copy)
	surface = Sprite2D.new()
	surface.name = "Surface"
	surface.texture = _white
	surface.centered = false
	surface.position = Vector2(rect.position * tile)
	surface.scale = Vector2(rect.size * tile)
	surface.material = surface_material
	add_child(surface)
	_holder = Node2D.new()
	_holder.name = "Reflections"
	add_child(_holder)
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
		_drop_unseen(_reflections, {})
		_drop_unseen(_surf_shadows, {})
		set_process(false)
		return
	var origin: Vector2 = to_global(Vector2(grid.rect.position * grid.tile_size))
	_copy.visible = in_view(origin)
	if origin != _origin:
		_origin = origin
		reflection_material.set_shader_parameter(&"mask_origin", origin)
	var seen: Dictionary[TesseraActor, bool] = {}
	for node: TesseraActor in map.actor_nodes():
		seen[node] = true
		_reflect(node)
	_drop_unseen(_reflections, seen)
	_drop_unseen(_surf_shadows, seen)


## Frees the copies (reflections, surf shadows) of characters gone from the map, also of those
## already freed (a wild Pokémon that went away), whose keys can no longer be read or erased: the
## dictionary is filled again with the ones kept.
func _drop_unseen(copies: Dictionary, seen: Dictionary[TesseraActor, bool]) -> void:
	var keys: Array = copies.keys()
	var values: Array = copies.values()
	copies.clear()
	for i: int in keys.size():
		var key: Variant = keys[i]
		if is_instance_valid(key) and seen.has(key as TesseraActor):
			copies[key] = values[i]
		elif is_instance_valid(values[i]):
			(values[i] as Node).queue_free()


## Whether any of the map, whose first cell is at `origin`, is on the screen.
func in_view(origin: Vector2) -> bool:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return true
	var shown: Rect2 = viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()
	return shown.intersects(Rect2(origin, Vector2(grid.rect.size * grid.tile_size)))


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


## The shadow drawn on the water under a surfing character, null when it has none now.
func surf_shadow_of(node: TesseraActor) -> Sprite2D:
	var shadow: Sprite2D = _surf_shadows.get(node)
	return shadow if shadow != null and shadow.visible else null


## A character on the water (surfing) casts a shadow on it, under what it rides.
func _shade(node: TesseraActor, body: Sprite2D) -> void:
	var wanted: bool = body != null and body.texture != null and node.is_visible_in_tree() and node.actor != null and node.shadow and (node.actor.swimming or node.is_riding())
	var shadow: Sprite2D = _surf_shadows.get(node)
	if not wanted:
		if shadow != null:
			shadow.visible = false
		return
	if shadow == null:
		shadow = Sprite2D.new()
		shadow.modulate = SURF_SHADOW_COLOR
		_holder.add_child(shadow)
		_surf_shadows[node] = shadow
	var width: int = int(float(body.texture.get_width()) / float(maxi(1, body.hframes)) * surf_shadow_scale)
	shadow.texture = TesseraActor.shadow_texture(width)
	shadow.self_modulate = Color(1, 1, 1, 1.0 / maxf(0.01, TesseraActor.SHADOW_ALPHA))
	shadow.visible = true
	shadow.global_position = node.global_position + Vector2(0, -3)


func _reflect(node: TesseraActor) -> void:
	var body: Sprite2D = node.body_sprite()
	_shade(node, body)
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
