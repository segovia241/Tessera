class_name TMapView3D
extends Node3D
## What the player sees of a TesseraMap3D: the camera of Black 2 / White 2's field, behind and above
## the player, and every character of the map drawn standing on the 3D ground. The map itself keeps
## working on its 2D nodes (characters, warps, followers, scripts); this node only shows them: each
## frame it copies every sprite a character draws (its sheet's frame, the surf mount, a balloon) to a
## picture that faces the camera at the character's place, and lays its shadow on the ground. The step
## effects that stand on a cell (TStepEffectSprite: tall grass over the feet) are shown the same way;
## the ones that turn with the walker (footprints, flat on the ground in 2D) are not.
##
## Something a character draws in code instead of with a Sprite2D (a balloon over its head) is shown
## when its node has a method `view_picture()` that returns what it draws now: `texture`, `region`
## (Rect2 of the texture) and `corner` (Vector2, the picture's top left from the node), or an empty
## Dictionary for nothing.

const CAMERA_AIM: float = 0.25
const SHADER: Shader = preload("res://addons/tessera_runtime/maps3d/t_actor_3d.gdshader")
const SHADOW_LIFT: float = 1.0 / 16.0
const SHADOW_BACK: float = 2.5 / 16.0
const LAYER_STEP: float = 0.02
const EFFECT_FRONT: float = 0.3
const EFFECT_BEHIND: float = 0.1
const PICTURE_METHOD: StringName = &"view_picture"

var map: TesseraMap3D
var camera: Camera3D

var _figures: Dictionary[int, Node3D] = {}
var _effects: Dictionary[int, Node3D] = {}
var _quad: QuadMesh
var _shadow_materials: Dictionary[Texture2D, StandardMaterial3D] = {}


func setup(p_map: TesseraMap3D) -> void:
	map = p_map
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	camera = Camera3D.new()
	camera.fov = map.camera_fov
	camera.rotation_degrees = Vector3(-map.camera_pitch, 0.0, 0.0)
	add_child(camera)
	camera.make_current()
	sync()


func _process(_delta: float) -> void:
	sync()


## The place of a character of the map on the 3D ground, in the map's cells.
func place_of(node: TesseraActor) -> Vector3:
	var tile: float = float(map.get_tile_size())
	var local: Vector2 = map.to_local(node.global_position)
	var at: Vector2 = Vector2(local.x / tile, local.y / tile - 0.5)
	return Vector3(at.x, map.height_at_point(at), at.y)


func figure_of(node: TesseraActor) -> Node3D:
	return _figures.get(node.get_instance_id()) if is_instance_valid(node) else null


func sync() -> void:
	if map == null:
		return
	var seen: Dictionary[int, bool] = {}
	for node: TesseraActor in map.actor_nodes():
		if not is_instance_valid(node):
			continue
		var id: int = node.get_instance_id()
		seen[id] = true
		if not _figures.has(id):
			var made: Node3D = Node3D.new()
			add_child(made)
			_figures[id] = made
		_show(node, _figures[id])
	_forget(_figures, seen)
	_sync_effects()
	_follow()


func effect_figure_of(sprite: TStepEffectSprite) -> Node3D:
	return _effects.get(sprite.get_instance_id()) if is_instance_valid(sprite) else null


func _forget(figures: Dictionary[int, Node3D], seen: Dictionary[int, bool]) -> void:
	for id: int in figures.keys():
		if not seen.has(id):
			figures[id].queue_free()
			figures.erase(id)


func _sync_effects() -> void:
	var seen: Dictionary[int, bool] = {}
	for child: Node in map.get_children():
		var sprite: TStepEffectSprite = child as TStepEffectSprite
		if sprite == null or sprite.is_queued_for_deletion() or sprite.effect == null or sprite.effect.turn:
			continue
		var id: int = sprite.get_instance_id()
		seen[id] = true
		if not _effects.has(id):
			var made: Node3D = Node3D.new()
			add_child(made)
			_effects[id] = made
		_show_effect(sprite, _effects[id])
	_forget(_effects, seen)


func _show_effect(sprite: TStepEffectSprite, figure: Node3D) -> void:
	var tile: float = float(map.get_tile_size())
	var at: Vector2 = Vector2(float(sprite.cell.x) + 0.5, float(sprite.cell.y) + 0.5)
	figure.position = Vector3(at.x, map.height_at_point(at), at.y)
	figure.visible = sprite.visible and sprite.texture != null
	if not figure.visible:
		return
	var piece: MeshInstance3D = _piece(figure, 0)
	var size: Vector2 = sprite.region_rect.size
	var corner: Vector2 = sprite.position - (map.cell_to_local(sprite.cell) + Vector2(tile / 2.0, tile)) + sprite.offset
	corner.y = roundf(corner.y)
	_draw(piece, sprite.texture, sprite.region_rect, corner, size, false, EFFECT_FRONT if sprite.effect.front else EFFECT_BEHIND)


func _follow() -> void:
	var players: Array[TesseraPlayer] = map.get_players()
	if players.is_empty() or figure_of(players[0]) == null:
		return
	var pitch: float = deg_to_rad(map.camera_pitch)
	var aim: Vector3 = figure_of(players[0]).position + Vector3(0.0, CAMERA_AIM, 0.0)
	camera.position = aim + Vector3(0.0, sin(pitch), cos(pitch)) * map.camera_distance
	camera.fov = _snapped_fov(float(get_viewport().get_visible_rect().size.y))


## From a pixel of the screen, as (x, y, 1), to the point of the ground it shows, in the map's pixels
## (divide x and y by z): where the camera's ray through the pixel meets the level the player stands
## on. Screen effects that lie on the ground (cloud shadows) are placed with it.
func ground_view() -> Basis:
	var size: Vector2 = get_viewport().get_visible_rect().size
	var focal: float = size.y / (2.0 * tan(deg_to_rad(camera.fov) / 2.0))
	var to_ray: Basis = camera.global_basis * _rows(Vector3(1.0 / focal, 0.0, -size.x / (2.0 * focal)),
		Vector3(0.0, -1.0 / focal, size.y / (2.0 * focal)), Vector3(0.0, 0.0, -1.0))
	var eye: Vector3 = camera.global_position
	var players: Array[TesseraPlayer] = map.get_players()
	var level: float = figure_of(players[0]).position.y if not players.is_empty() and figure_of(players[0]) != null else 0.0
	var drop: float = level - eye.y
	var tile: float = float(map.get_tile_size())
	return _rows(Vector3(drop, eye.x, 0.0) * tile, Vector3(0.0, eye.z, drop) * tile, Vector3(0.0, 1.0, 0.0)) * to_ray


func _rows(a: Vector3, b: Vector3, c: Vector3) -> Basis:
	return Basis(a, b, c).transposed()


func _snapped_fov(lines: float) -> float:
	var texel: float = map.sprite_texel / 16.0
	var depth: float = map.camera_distance + CAMERA_AIM * sin(deg_to_rad(map.camera_pitch))
	var exact: float = texel * lines / (2.0 * depth * tan(deg_to_rad(map.camera_fov) / 2.0))
	if not map.sprite_pixel_perfect or lines <= 0.0 or exact <= 0.0:
		return map.camera_fov
	var low: int = maxi(1, floori(exact))
	var k: int = low if absf(log(exact / low)) <= absf(log((low + 1) / exact)) else low + 1
	if map.sprite_scale > 0:
		k = map.sprite_scale
	return rad_to_deg(2.0 * atan(texel * lines / (2.0 * depth * k)))


func _show(node: TesseraActor, figure: Node3D) -> void:
	figure.position = place_of(node)
	figure.visible = _is_shown(node)
	if not figure.visible:
		return
	var sprites: Array[Sprite2D] = []
	var places: Array[Vector2] = []
	var pictures: Array[Dictionary] = []
	_collect(node, Vector2.ZERO, sprites, places, pictures)
	var used: int = 0
	for i: int in sprites.size():
		var sprite: Sprite2D = sprites[i]
		var piece: MeshInstance3D = _piece(figure, used)
		used += 1
		var size: Vector2 = sprite.get_rect().size
		var corner: Vector2 = places[i] + sprite.get_rect().position
		if node.is_shadow(sprite):
			_lay_shadow(piece, sprite, size)
			continue
		_draw(piece, sprite.texture, _region(sprite, size), corner, size, sprite.flip_h, 0.25 + LAYER_STEP * i)
	for picture: Dictionary in pictures:
		var region: Rect2 = picture["region"] as Rect2
		_draw(_piece(figure, used), picture["texture"] as Texture2D, region, picture["corner"] as Vector2, region.size, false, 0.25 + LAYER_STEP * used)
		used += 1
	for i: int in range(used, figure.get_child_count()):
		(figure.get_child(i) as MeshInstance3D).visible = false


func _draw(piece: MeshInstance3D, sheet: Texture2D, region: Rect2, corner: Vector2, size: Vector2, flip: bool, forward: float) -> void:
	var material: ShaderMaterial = piece.get_meta(&"figure") as ShaderMaterial
	piece.material_override = material
	piece.transform = Transform3D.IDENTITY
	material.set_shader_parameter("sheet", sheet)
	material.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	material.set_shader_parameter("offset", Vector2(corner.x + size.x / 2.0, -(corner.y + size.y)))
	material.set_shader_parameter("texel", map.sprite_texel / 16.0)
	material.set_shader_parameter("snap", map.sprite_pixel_perfect)
	material.set_shader_parameter("flip", flip)
	material.set_shader_parameter("forward", forward)


func _is_shown(node: TesseraActor) -> bool:
	var at: Node = node
	while at != null and at != map:
		var item: CanvasItem = at as CanvasItem
		if item != null and not item.visible:
			return false
		at = at.get_parent()
	return true


func _collect(from: Node, at: Vector2, sprites: Array[Sprite2D], places: Array[Vector2], pictures: Array[Dictionary]) -> void:
	for child: Node in from.get_children(true):
		if child is TesseraActor:
			continue
		var item: Node2D = child as Node2D
		if item == null or not item.visible:
			continue
		var sprite: Sprite2D = item as Sprite2D
		if sprite != null and sprite.texture != null:
			sprites.append(sprite)
			places.append(at + sprite.position)
		elif item.has_method(PICTURE_METHOD):
			var picture: Dictionary = item.call(PICTURE_METHOD) as Dictionary
			if picture.get("texture") is Texture2D and picture.get("region") is Rect2:
				picture["corner"] = at + item.position + (picture.get("corner", Vector2.ZERO) as Vector2)
				pictures.append(picture)
		_collect(item, at + item.position, sprites, places, pictures)


func _region(sprite: Sprite2D, size: Vector2) -> Rect2:
	if sprite.region_enabled:
		return sprite.region_rect
	return Rect2(Vector2(sprite.frame_coords) * size, size)


func _piece(figure: Node3D, index: int) -> MeshInstance3D:
	if index < figure.get_child_count():
		var known: MeshInstance3D = figure.get_child(index) as MeshInstance3D
		known.visible = true
		return known
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.mesh = _quad
	piece.extra_cull_margin = 4.0
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	piece.set_meta(&"figure", material)
	figure.add_child(piece)
	return piece


func _lay_shadow(piece: MeshInstance3D, sprite: Sprite2D, size: Vector2) -> void:
	if not _shadow_materials.has(sprite.texture):
		var made: StandardMaterial3D = StandardMaterial3D.new()
		made.albedo_texture = sprite.texture
		made.albedo_color = sprite.modulate
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_materials[sprite.texture] = made
	piece.material_override = _shadow_materials[sprite.texture]
	var texel: float = map.sprite_texel / 16.0
	piece.transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0.0, 0.0)).scaled(Vector3(size.x * texel, 1.0, size.y * texel)),
		Vector3(0.0, SHADOW_LIFT, -SHADOW_BACK))
