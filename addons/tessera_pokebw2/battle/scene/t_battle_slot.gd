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

## Out of sight (`set_gone`), and its shadow alone (`set_shadow_gone`).
var gone: bool = false
var shadow_gone: bool = false
## B2W2's `hidden` of a sprite: it was already out of sight when a script hid it keeping that
## (`TBw2MoveAnimation.mon_vanish` 3), so the script's 4 leaves it so.
var gone_kept: bool = false
@export var sprite: Sprite2D
@export var shadow: Node2D
## Keep the bottom of every sprite on the marker whatever its size.
@export var feet_on_marker: bool = true

## A multiplier of this slot's sprite on top of the sheet's own scale (the player's side drawn
## larger). Keep the product with the sheet's scale a whole number so pixels stay square.
@export var sprite_scale: float = 1.0

var mon: TBattleState.Mon = null
var rest_position: Vector2 = Vector2.ZERO
var rest_scale: Vector2 = Vector2.ONE
var size_factor: float = 1.0
## Dynamaxed: shown giant (`TBattleEffects`), even when a big form was fitted under its usual size.
var giant: bool = false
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


## The Pokémon is out of sight: hidden at once, with its shadow (B2W2's `BtlvMcss_SetVanish`, as
## Fly's first turn leaves it until it strikes). `false` shows it again.
func set_gone(value: bool) -> void:
	gone = value
	if not value:
		gone_kept = false
	if sprite != null:
		sprite.visible = not value
	_show_shadow()


## Only the shadow is out of sight (B2W2's `BtlvMcss_SetShadowVanish`).
func set_shadow_gone(value: bool) -> void:
	shadow_gone = value
	_show_shadow()


func _show_shadow() -> void:
	if shadow != null:
		shadow.self_modulate.a = 0.0 if gone or shadow_gone else 1.0


func show_mon(value: TBattleState.Mon, value_sheet: TSpeciesSheet, tint: Color) -> void:
	mon = value
	gone = false
	gone_kept = false
	shadow_gone = false
	_show_shadow()
	form_species = ""
	size_factor = 1.0
	giant = false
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
	sprite.self_modulate = tint
	sprite.scale = full_scale()
	_fit_shadow()


## The sprite's scale at rest: its scale in the scene, times the sheet's scale, times
## `sprite_scale`, times effects (Dynamax).
func full_scale() -> Vector2:
	return rest_scale * size_factor * _sheet_scale * sprite_scale


## The box the Pokémon uses over its whole animation, in global coordinates.
func visible_rect() -> Rect2:
	if sprite == null or sprite.texture == null:
		return Rect2()
	var local: Rect2 = sprite.get_rect()
	var animated: TAnimatedSpeciesSprite = sprite as TAnimatedSpeciesSprite
	if animated != null and animated.sheet != null and animated.playing:
		local = animated.used_rect()
	return sprite.get_global_transform() * local


func reset_sprite() -> void:
	if sprite == null:
		return
	sprite.position = rest_position
	sprite.scale = full_scale()
	_fit_shadow()
	sprite.modulate = body_tint
	sprite.rotation = 0.0


func clear() -> void:
	mon = null
	form_species = ""
	size_factor = 1.0
	giant = false
	body_tint = Color.WHITE
	if sprite != null:
		sprite.visible = false
	if shadow != null:
		shadow.visible = false
	if hp_box != null:
		hp_box.visible = false


func is_empty() -> bool:
	return mon == null


func _fit_shadow() -> void:
	var species_shadow: TSpeciesShadow = shadow as TSpeciesShadow
	if species_shadow != null:
		species_shadow.fit_to(full_scale())
