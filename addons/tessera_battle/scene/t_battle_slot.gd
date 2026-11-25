class_name TBattleSlot
extends Marker2D
## One place on the field. The marker is where the Pokémon stands (the bottom of its sprite); move it
## in the editor to move the Pokémon. `near` slots belong to the side this client plays, `index` is
## the position letter (0 = a, 1 = b, 2 = c). `hp_box` is the HP box that shows this slot's Pokémon.

@export var near: bool = false
@export_range(0, 2) var index: int = 0
@export var hp_box: TBattleHpBox
@export var sprite: Sprite2D
@export var shadow: Node2D
## Keep the bottom of every sprite on the marker whatever its size.
@export var feet_on_marker: bool = true

var mon: TBattleState.Mon = null
var rest_position: Vector2 = Vector2.ZERO
var rest_scale: Vector2 = Vector2.ONE
var size_factor: float = 1.0
var body_tint: Color = Color.WHITE


func _ready() -> void:
	if sprite != null:
		rest_position = sprite.position
		rest_scale = sprite.scale


func letter() -> String:
	return char(97 + index)


func show_mon(value: TBattleState.Mon, texture: Texture2D, tint: Color) -> void:
	mon = value
	if sprite != null:
		sprite.texture = texture
		sprite.self_modulate = tint
		if feet_on_marker and texture != null:
			sprite.centered = true
			sprite.offset = Vector2(0.0, -texture.get_height() * 0.5)
		size_factor = 1.0
		body_tint = Color.WHITE
		reset_sprite()
		sprite.visible = true
	if shadow != null:
		shadow.visible = true
	if hp_box != null:
		hp_box.show_mon(value)


func set_texture(texture: Texture2D, tint: Color) -> void:
	if sprite == null:
		return
	sprite.texture = texture
	sprite.self_modulate = tint
	if feet_on_marker and texture != null:
		sprite.offset = Vector2(0.0, -texture.get_height() * 0.5)


func reset_sprite() -> void:
	if sprite == null:
		return
	sprite.position = rest_position
	sprite.scale = rest_scale * size_factor
	sprite.modulate = body_tint
	sprite.rotation = 0.0


func clear() -> void:
	mon = null
	size_factor = 1.0
	body_tint = Color.WHITE
	if sprite != null:
		sprite.visible = false
	if shadow != null:
		shadow.visible = false
	if hp_box != null:
		hp_box.visible = false


func is_empty() -> bool:
	return mon == null
