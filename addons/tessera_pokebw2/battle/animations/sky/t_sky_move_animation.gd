class_name TSkyMoveAnimation
extends TBattleMoveAnimation
## A battle animation of Pokémon Essentials, imported from the Sky base
## (`Data/PkmnAnimations.rxdata`) by `tools/pokebw2/import_move_animations.py sky`.
##
## The `play` animation of the `AnimationPlayer` runs at Essentials' 20 frames per second. Every cel
## is a `TSkyCell` under `Cells/<name>/Sprite` with one track per value that changes, in
## Essentials' own 512x384 coordinates (the user on (128, 224), the target on (384, 96)), so the
## scene plays in the editor as the animation was drawn. In battle each cel's parent is moved and
## sized so that those two points fall on the real Pokémon, as Essentials does by `focus`:
## the target (1), the user (2), the line from one to the other (3, mirrored when the user is on the
## right) or the screen (4). Cels behind the Pokémon (`priority` 0 and 2) are drawn under them.
## Method keys on this node: `sound`, `cry`, `set_layer` and `change_layer` (the background and the
## foreground of the animation).
##
## An "OppMove" animation (`<id>_opp.tscn`) is drawn with the foe on the left: `TBattleEffects` gives
## it the user and the target swapped, as Essentials does.

const USER_POINT: Vector2 = Vector2(128.0, 224.0)
const TARGET_POINT: Vector2 = Vector2(384.0, 96.0)
const SCREEN: Vector2 = Vector2(512.0, 384.0)
const ANIMATION: StringName = &"play"
## Between these shares of the way from the focused Pokémon's point to the other's, a cel's place
## goes from the focused Pokémon to the other (`_anchored`).
const ANCHOR_BLEND: Vector2 = Vector2(0.4, 0.6)

## Degrees the sheet's hue is turned (the animation's own).
@export var hue: float = 0.0
## The scale Essentials draws its Pokémon at: a cel is sized by the real Pokémon's scale over it.
@export var base_scale: float = 2.0
## The screen's size when the animation is not drawn in a viewport. In battle, cels that follow the
## screen and the background and foreground cover the screen the camera shows, wherever the stage is:
## Essentials' 512x384 screen is stretched over it, and a cel that follows the screen grows by the
## larger of the two stretches, so cels laid edge to edge (Origin Pulse's white flash) still meet.
@export var view_size: Vector2 = Vector2(640.0, 360.0)


class Layer:
	var sprite: Sprite2D = null
	var fill: ColorRect = null
	var offset: Vector2 = Vector2.ZERO
	var opacity: float = 0.0
	var color: Color = Color(0.0, 0.0, 0.0, 0.0)
	var from_offset: Vector2 = Vector2.ZERO
	var from_opacity: float = 0.0
	var from_color: Color = Color(0.0, 0.0, 0.0, 0.0)
	var to_offset: Vector2 = Vector2.ZERO
	var to_opacity: float = 0.0
	var to_color: Color = Color(0.0, 0.0, 0.0, 0.0)
	var time: float = 0.0
	var length: float = 0.0


var _space: Node2D = null
var _player: AnimationPlayer = null
var _cells: Node2D = null
var _behind: Node2D = null
var _copies: Dictionary[TSkyCell, Sprite2D] = {}
var _user_center: Vector2 = USER_POINT
var _target_center: Vector2 = TARGET_POINT
var _user_size: float = 1.0
var _target_size: float = 1.0
var _touched: Dictionary[TBattleSlot, bool] = {}
var _layers: Dictionary[bool, Layer] = {}
var _running: bool = false


func _ready() -> void:
	set_process(false)


func _start(_variant: int) -> void:
	_space = get_parent() as Node2D
	_player = animation_player()
	_cells = get_node_or_null(^"Cells") as Node2D
	if _space == null or _player == null or _cells == null or user == null or not _player.has_animation(ANIMATION):
		_end()
		return
	_user_center = _center(user)
	_target_center = _center(target)
	_user_size = absf(user.full_scale().x) / base_scale
	_target_size = absf(target.full_scale().x) / base_scale
	_behind = Node2D.new()
	_behind.name = &"MoveBehind"
	_space.add_child(_behind)
	_space.move_child(_behind, _first_slot_index())
	for anchor: Node in _cells.get_children():
		var cell: TSkyCell = anchor.get_child(0) as TSkyCell if anchor.get_child_count() > 0 else null
		if cell != null and hue != 0.0:
			cell.hue = hue
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	_player.animation_finished.connect(_on_finished)
	_player.play(ANIMATION)
	_running = true
	_player.advance(0.0)
	_place()
	set_process(true)


func _process(delta: float) -> void:
	if not _running:
		return
	var step: float = delta * speed
	_player.advance(step)
	for layer: Layer in _layers.values():
		_step_layer(layer, step)
		_show_layer(layer)
	if _running:
		_place()


func _on_finished(_animation: StringName) -> void:
	_running = false
	set_process(false)
	_restore()
	_end()


func _exit_tree() -> void:
	_restore()


func _restore() -> void:
	for slot: TBattleSlot in _touched:
		if is_instance_valid(slot) and slot.sprite != null:
			slot.sprite.position = slot.rest_position
			slot.sprite.scale = slot.full_scale()
			slot.sprite.rotation = 0.0
			slot.sprite.modulate = slot.body_tint
			slot.sprite.visible = true
	_touched.clear()
	if _behind != null and is_instance_valid(_behind) and not _behind.is_queued_for_deletion():
		_behind.queue_free()
	_behind = null


func _first_slot_index() -> int:
	for child: Node in _space.get_children():
		if child is TBattleSlot:
			return child.get_index()
	return 0


## The middle of a Pokémon, in the layout's coordinates.
func _center(slot: TBattleSlot) -> Vector2:
	var rect: Rect2 = slot.visible_rect()
	if rect.size == Vector2.ZERO:
		return slot.position
	return _space.get_global_transform().affine_inverse() * rect.get_center()


## Where a point of Essentials' screen goes for a focus: x and y on the stage, z the cel's size and,
## in w, -1 when the cel is mirrored.
func place_of(point: Vector2, focus: int) -> Vector4:
	match focus:
		1:
			return _anchored(point, false)
		2:
			return _anchored(point, true)
		3:
			var along: Vector2 = (point - USER_POINT) / (TARGET_POINT - USER_POINT)
			var at: Vector2 = _user_center + along * (_target_center - _user_center)
			var size: float = lerpf(_user_size, _target_size, clampf(along.x, 0.0, 1.0))
			return Vector4(at.x, at.y, size, -1.0 if _target_center.x < _user_center.x else 1.0)
	var view: Rect2 = _view_in(_space)
	var stretch: Vector2 = view.size / SCREEN
	var on_screen: Vector2 = view.position + point * stretch
	return Vector4(on_screen.x, on_screen.y, maxf(stretch.x, stretch.y), 1.0)


## Where a cel focused on the user (`on_user`) or the target goes. Essentials draws in screen
## coordinates with the two Pokémon at fixed points, and a focus only adds how far that Pokémon is
## from its point. A cel drawn by the focused Pokémon moves and grows with it; one drawn by the other
## Pokémon (an OppMove's charge above the foe, Dragon Ascent's dive onto the target) is placed from
## that other Pokémon instead, so it lands on it wherever the two stand on Tessera's stage. Between
## the two the place is blended, so a cel crossing over never jumps.
func _anchored(point: Vector2, on_user: bool) -> Vector4:
	var own_point: Vector2 = USER_POINT if on_user else TARGET_POINT
	var other_point: Vector2 = TARGET_POINT if on_user else USER_POINT
	var own_size: float = _user_size if on_user else _target_size
	var other_size: float = _target_size if on_user else _user_size
	var own: Vector2 = (_user_center if on_user else _target_center) + (point - own_point) * own_size
	var other: Vector2 = (_target_center if on_user else _user_center) + (point - other_point) * other_size
	var to_own: float = point.distance_to(own_point)
	var to_other: float = point.distance_to(other_point)
	var weight: float = smoothstep(ANCHOR_BLEND.x, ANCHOR_BLEND.y, to_own / maxf(to_own + to_other, 0.001))
	var at: Vector2 = own.lerp(other, weight)
	return Vector4(at.x, at.y, lerpf(own_size, other_size, weight), 1.0)


## The screen as `node` sees it, in its own coordinates: the stage the animation is drawn in is
## moved and scaled by the camera, so the screen's corner is rarely its origin.
func _view_in(node: Node2D) -> Rect2:
	if node == null or not node.is_inside_tree():
		return Rect2(Vector2.ZERO, view_size)
	var into: Transform2D = node.get_global_transform_with_canvas().affine_inverse()
	var corner: Vector2 = into * Vector2.ZERO
	return Rect2(corner, into * get_viewport_rect().size - corner)


func _place() -> void:
	for anchor: Node in _cells.get_children():
		var holder: Node2D = anchor as Node2D
		var cell: TSkyCell = anchor.get_child(0) as TSkyCell if anchor.get_child_count() > 0 else null
		if holder == null or cell == null:
			continue
		var placed: Vector4 = place_of(cell.position, cell.focus)
		var at: Vector2 = Vector2(placed.x, placed.y)
		var size: Vector2 = Vector2(placed.z * placed.w, placed.z)
		if cell.role != 0:
			holder.visible = false
			_move_battler(user if cell.role == TSkyCell.ROLE_USER else target, cell, cell.role == TSkyCell.ROLE_USER)
			continue
		holder.scale = size
		holder.position = at - cell.position * size
		var copy: Sprite2D = _copies.get(cell) as Sprite2D
		if not cell.is_behind():
			holder.visible = true
			if copy != null:
				copy.visible = false
			continue
		holder.visible = false
		if copy == null:
			copy = Sprite2D.new()
			_behind.add_child(copy)
			_copies[cell] = copy
		copy.texture = cell.texture
		copy.hframes = cell.hframes
		copy.vframes = cell.vframes
		copy.frame = cell.frame
		copy.flip_h = cell.flip_h
		copy.modulate = cell.modulate
		copy.material = cell.material
		copy.visible = cell.visible
		copy.position = at
		copy.scale = cell.scale * size
		copy.rotation = cell.rotation


## A cel that is the user's or the target's own sprite moves the Pokémon itself.
func _move_battler(slot: TBattleSlot, cell: TSkyCell, is_user: bool) -> void:
	if slot == null or slot.sprite == null:
		return
	_touched[slot] = true
	var placed: Vector4 = _anchored(cell.position, is_user)
	var own_center: Vector2 = _user_center if is_user else _target_center
	slot.sprite.position = slot.rest_position + Vector2(placed.x, placed.y) - own_center
	slot.sprite.scale = slot.full_scale() * cell.scale
	slot.sprite.rotation = cell.rotation
	slot.sprite.modulate = Color(slot.body_tint.r, slot.body_tint.g, slot.body_tint.b, cell.modulate.a)
	slot.sprite.visible = cell.visible


# --- Method keys --------------------------------------------------------------------------------

## A sound: `volume` and `pitch` out of 100.
func sound(stream: AudioStream, volume: int, pitch: int) -> void:
	_play_stream(stream, volume / 100.0, pitch / 100.0)


## The user's cry (a sound timing without a file). Not played yet.
func cry(_volume: int, _pitch: int) -> void:
	pass


## Sets the animation's background (or foreground, `front`) at once: a graphic that fills the
## stage, moved by (`x`, `y`), or without one a plain colour. Values are Essentials' (0 to 255);
## null leaves 0.
func set_layer(front: bool, texture: Texture2D, x: Variant, y: Variant, opacity: Variant, red: Variant, green: Variant, blue: Variant, alpha: Variant) -> void:
	var layer: Layer = _layer(front)
	layer.sprite.texture = texture
	layer.offset = Vector2(_number(x, 0.0), _number(y, 0.0))
	layer.opacity = _number(opacity, 0.0)
	layer.color = Color(_number(red, 0.0) / 255.0, _number(green, 0.0) / 255.0, _number(blue, 0.0) / 255.0, _number(alpha, 0.0) / 255.0)
	layer.length = 0.0
	_show_layer(layer)


## Moves and recolours the background or foreground over `frames` frames; null keeps a value:
## where it is going when a change is still running (Essentials gives several changes at the same
## frame, one for the opacity and one for the place), else the one it has.
func change_layer(front: bool, frames: int, x: Variant, y: Variant, opacity: Variant, red: Variant, green: Variant, blue: Variant, alpha: Variant) -> void:
	var layer: Layer = _layer(front)
	var running: bool = layer.length > 0.0
	var kept_offset: Vector2 = layer.to_offset if running else layer.offset
	var kept_opacity: float = layer.to_opacity if running else layer.opacity
	var kept_color: Color = layer.to_color if running else layer.color
	layer.from_offset = layer.offset
	layer.from_opacity = layer.opacity
	layer.from_color = layer.color
	layer.to_offset = Vector2(_number(x, kept_offset.x), _number(y, kept_offset.y))
	layer.to_opacity = _number(opacity, kept_opacity)
	layer.to_color = Color(_number(red, kept_color.r * 255.0) / 255.0, _number(green, kept_color.g * 255.0) / 255.0, _number(blue, kept_color.b * 255.0) / 255.0, _number(alpha, kept_color.a * 255.0) / 255.0)
	layer.time = 0.0
	layer.length = maxf(frames, 1) / 20.0


func _number(value: Variant, default: float) -> float:
	return float(value) if value is int or value is float else default


func _layer(front: bool) -> Layer:
	if _layers.has(front):
		return _layers[front]
	var layer: Layer = Layer.new()
	var parent: Node2D = self if front else _behind
	layer.fill = ColorRect.new()
	layer.fill.size = view_size
	layer.fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.sprite = Sprite2D.new()
	layer.sprite.centered = false
	layer.sprite.region_enabled = true
	layer.sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	parent.add_child(layer.fill)
	parent.add_child(layer.sprite)
	if front:
		layer.fill.z_index = 1
		layer.sprite.z_index = 1
	else:
		parent.move_child(layer.sprite, 0)
		parent.move_child(layer.fill, 0)
	_layers[front] = layer
	return layer


func _step_layer(layer: Layer, step: float) -> void:
	if layer.length <= 0.0:
		return
	layer.time = minf(layer.time + step, layer.length)
	var weight: float = layer.time / layer.length
	layer.offset = layer.from_offset.lerp(layer.to_offset, weight)
	layer.opacity = lerpf(layer.from_opacity, layer.to_opacity, weight)
	layer.color = layer.from_color.lerp(layer.to_color, weight)
	if layer.time >= layer.length:
		layer.length = 0.0
	_show_layer(layer)


func _show_layer(layer: Layer) -> void:
	var shown: float = clampf(layer.opacity / 255.0, 0.0, 1.0)
	var with_graphic: bool = layer.sprite.texture != null
	var view: Rect2 = _view_in(layer.fill.get_parent() as Node2D)
	layer.fill.position = view.position
	layer.fill.size = view.size
	layer.sprite.position = view.position
	layer.sprite.visible = with_graphic and shown > 0.0
	layer.fill.visible = not with_graphic and shown > 0.0
	if with_graphic:
		var texture_size: Vector2 = layer.sprite.texture.get_size()
		layer.sprite.scale = view.size / SCREEN
		layer.sprite.region_rect = Rect2(Vector2(-layer.offset.x, -layer.offset.y).posmodv(texture_size), SCREEN)
		layer.sprite.modulate = Color(1.0, 1.0, 1.0, shown)
	else:
		layer.fill.color = Color(layer.color.r, layer.color.g, layer.color.b, shown)
