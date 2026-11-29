class_name TBattleAbilityPopup
extends Control
## Black 2 / White 2's ability pop-up (`btlv_scu.c`, `BtlvScuAbilityWin`): a plate that slides in
## from its side's edge of the screen (the player's from the left, the foe's from the right) over
## 8 steps of 18 pixels, then shows its text a column of 8 pixels a step, the Pokémon's name from
## the left and its ability ending at the right, and flashes white. It stays until `dismiss`.
## The node is the pop-up at the DS's size (144x32); the battle scene draws it at x2.

const STEP: float = 1.0 / 60.0
const SLIDE_STEPS: int = 8
const SLIDE_PIXELS: float = 18.0
const TEXT_COLUMNS: int = 17
const COLUMN: float = 8.0
const FLASH_STEPS: int = 16
## Where B2W2 writes the two lines (`BtlvScuAbilityWin_DrawText`).
const NAME_X: float = 8.0
const NAME_Y: float = 7.0
const ABILITY_END: float = 132.0
const ABILITY_Y: float = 18.0
const LINES_APART: float = 12.0

@export var plate: TextureRect
@export var text_clip: Control
@export var name_label: Label
@export var ability_label: Label
@export var player_plate: Texture2D
@export var foe_plate: Texture2D
@export var slide_sound: AudioStream
@export var flash_sound: AudioStream
## Where the text's top is drawn above the line's own y (the font's blank rows).
@export var text_lift: float = 0.0
## Duration multiplier: 2 plays twice as fast, 0 skips the slide.
var speed: float = 1.0
## Who the pop-up is showing ("p2a: Jolteon|Volt Absorb"), empty while hidden.
var showing: String = ""

var _home: Vector2 = Vector2.ZERO
var _run: int = 0


func _ready() -> void:
	visible = false


## Shows `ability` of `pokemon`. `key` names who it is for: asked again for the one it shows, it
## does nothing. `home` is the pop-up's place (its parent's coordinates) once in.
func popup(key: String, foe: bool, pokemon: String, ability: String, home: Vector2, flashes: bool = true) -> void:
	if visible and showing == key:
		return
	_run += 1
	var run: int = _run
	showing = key
	_home = home
	plate.texture = foe_plate if foe else player_plate
	name_label.text = pokemon
	ability_label.text = ability
	_lay_text()
	text_clip.size.x = 0.0
	_set_flash(0.0)
	var away: float = SLIDE_PIXELS * float(SLIDE_STEPS) * scale.x * (1.0 if foe else -1.0)
	position = home + Vector2(away, 0.0)
	visible = true
	if speed <= 0.0:
		position = home
		text_clip.size.x = COLUMN * float(TEXT_COLUMNS)
		return
	TAudio.play_ui(slide_sound)
	for step: int in SLIDE_STEPS:
		await _wait_step()
		if run != _run:
			return
		position = home + Vector2(away * (1.0 - float(step + 1) / float(SLIDE_STEPS)), 0.0)
	for column: int in TEXT_COLUMNS:
		await _wait_step()
		if run != _run:
			return
		text_clip.size.x = COLUMN * float(column + 1)
	if not flashes:
		return
	TAudio.play_ui(flash_sound)
	for step: int in FLASH_STEPS:
		_set_flash(1.0 - float(step) / float(FLASH_STEPS))
		await _wait_step()
		if run != _run:
			return
	_set_flash(0.0)


## Takes the pop-up away at once, as B2W2 does.
func dismiss() -> void:
	_run += 1
	showing = ""
	visible = false


func _wait_step() -> void:
	await get_tree().create_timer(STEP / maxf(speed, 0.01)).timeout


func _set_flash(amount: float) -> void:
	var shader_material: ShaderMaterial = material as ShaderMaterial
	if shader_material != null:
		shader_material.set_shader_parameter(&"flash", amount)


## The name from the left and the ability ending at the right, drawn nearer each other when they
## would stand less than `LINES_APART` over one another.
func _lay_text() -> void:
	var name_width: float = name_label.get_minimum_size().x
	var ability_width: float = ability_label.get_minimum_size().x
	var name_end: float = name_width + NAME_X
	var ability_x: float = ABILITY_END - ability_width
	var overlap: float = name_end - ability_x
	if overlap < LINES_APART:
		var shift: float = LINES_APART - overlap
		var half: float = floorf(shift / 2.0)
		name_end += half
		ability_x -= shift - half
	name_label.position = Vector2(maxf(name_end - name_width, 0.0), NAME_Y - text_lift)
	ability_label.position = Vector2(maxf(ability_x, 0.0), ABILITY_Y - text_lift)
