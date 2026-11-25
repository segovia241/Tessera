class_name TBattleSlot
extends Marker2D
## One place on the field. The marker is where the Pokémon stands (the bottom of its sprite); move it
## in the editor to move the Pokémon. `near` slots belong to the side this client plays, `index` is
## the position letter (0 = a, 1 = b, 2 = c). `hp_box` is the HP box that shows this slot's Pokémon.
## `sprite` is usually a `TAnimatedSpeciesSprite` (feet on its origin, animated sheets shown at
## their `sheet_scale` on top of the node's own scale) with a `TSpeciesShadow` child as `shadow`.

@export var near: bool = false
@export_range(0, 2) var index: int = 0
@export var hp_box: TBattleHpBox
@export var sprite: Sprite2D
@export var shadow: Node2D
## Keep the bottom of every sprite on the marker whatever its size.
@export var feet_on_marker: bool = true
## Largest on-screen size of a Pokémon at rest: the box it uses over its whole animation, at the
## sprite's scale times the sheet's. Bigger ones are scaled down to fit (Dynamax grows on top of
## that). Zero: no limit.
@export var fit_size: Vector2 = Vector2.ZERO

var mon: TBattleState.Mon = null
var rest_position: Vector2 = Vector2.ZERO
var rest_scale: Vector2 = Vector2.ONE
var size_factor: float = 1.0
var body_tint: Color = Color.WHITE
## The species whose sheet is shown when it is not the Pokémon's own (a Gigantamax form).
var form_species: String = ""
var sheet: TSpeciesSheet = null

var _sheet_scale: float = 1.0


func _ready() -> void:
	if sprite != null:
		rest_position = sprite.position
		rest_scale = sprite.scale


func letter() -> String:
	return char(97 + index)


func show_mon(value: TBattleState.Mon, value_sheet: TSpeciesSheet, tint: Color) -> void:
	mon = value
	form_species = ""
	size_factor = 1.0
	body_tint = Color.WHITE
	set_sheet(value_sheet, tint)
	if sprite != null:
		reset_sprite()
		sprite.visible = true
	if shadow != null:
		shadow.modulate = Color.WHITE
		if not shadow is TSpeciesShadow:
			shadow.visible = true
	if hp_box != null:
		hp_box.show_mon(value)


## Shows another sheet (a form change) from its first frame, keeping position and size effects.
func set_sheet(value: TSpeciesSheet, tint: Color) -> void:
	sheet = value
	if sprite == null:
		return
	var animated: TAnimatedSpeciesSprite = sprite as TAnimatedSpeciesSprite
	if animated != null:
		animated.setup(value)
		_sheet_scale = animated.sheet_scale()
	else:
		sprite.texture = value.texture if value != null else null
		_sheet_scale = 1.0
		if feet_on_marker and sprite.texture != null:
			sprite.centered = true
			sprite.offset = Vector2(0.0, -sprite.texture.get_height() * 0.5)
	_sheet_scale *= _fit_factor(value)
	sprite.self_modulate = tint
	sprite.scale = full_scale()


## The sprite's scale at rest: its scale in the scene, times the sheet's scale, times effects
## (Dynamax).
func full_scale() -> Vector2:
	return rest_scale * size_factor * _sheet_scale


## The box the Pokémon uses over its whole animation, in global coordinates.
func visible_rect() -> Rect2:
	if sprite == null or sprite.texture == null:
		return Rect2()
	var local: Rect2 = sprite.get_rect()
	var animated: TAnimatedSpeciesSprite = sprite as TAnimatedSpeciesSprite
	if animated != null and animated.sheet != null and not sprite.region_enabled:
		local = animated.used_rect()
	return sprite.get_global_transform() * local


func _fit_factor(value: TSpeciesSheet) -> float:
	if value == null or fit_size.x <= 0.0 or fit_size.y <= 0.0:
		return 1.0
	var size: Vector2 = Vector2(value.used.size) * (rest_scale * _sheet_scale).abs()
	if size.x <= 0.0 or size.y <= 0.0:
		return 1.0
	return minf(1.0, minf(fit_size.x / size.x, fit_size.y / size.y))


func reset_sprite() -> void:
	if sprite == null:
		return
	sprite.position = rest_position
	sprite.scale = full_scale()
	sprite.modulate = body_tint
	sprite.rotation = 0.0


func clear() -> void:
	mon = null
	form_species = ""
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
