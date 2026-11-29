class_name TBattleMoveButton
extends Button
## One move of the move menu. Its optional parts: Black 2 / White 2's move plate in the move type's
## colour (`plate_dir`/move_<type>_<state>.png, tools/pokebw2/import_battle_ui.py; move_none for an
## empty slot; empty `plate_dir` keeps the theme's look), a `type_badge` (a TextureRect shows the
## type's icon from `type_icon_dir`, any other control is tinted with the type colour), a PP label
## a `cursor` shown while the button has focus, a `fill` tinted with the type's colour (the frame
## turns black on focus, from the theme), a `category_badge` (the category's icon from `category_icon_dir`) and an
## `effect_label` (how well the move works, given by the menu). It keeps what it shows
## (`type_name`, `category`, `pp`, `max_pp`).

const STATES: Dictionary[StringName, String] = {&"normal": "normal", &"hover": "lit", &"focus": "lit",
	&"pressed": "pressed", &"hover_pressed": "pressed", &"disabled": "disabled"}

const EMPTY_FILL: Color = Color(0.224, 0.224, 0.322, 1)
## How a plate shows behind a move without the focus: black at a quarter, as PBS tints its own.
const FAINT_PLATE: Color = Color(0, 0, 0, 0.25)

static var _plates: Dictionary[String, StyleBoxTexture] = {}

@export var plate_dir: String = "res://addons/tessera_pokebw2/battle/scene/art/bw2/"
## Draw the plate only for the button that has focus or is pressed (the others show bare text).
@export var plate_on_focus_only: bool = false
## Write `type_label` in the type's colour.
@export var type_label_colored: bool = false
@export var type_icon_dir: String = "res://addons/tessera_pokebw2/art/bw2/ui/summary/types/"
@export var name_label: Label
@export var type_badge: Control
@export var type_label: Label
@export var pp_label: Label
## What the PP label says, `{pp}` and `{max}` replaced (a translation key or the text itself).
@export var pp_text: String = "BATTLE_PP"
@export var cursor: CanvasItem
## Where the type's picture comes from; set, `type_badge` shows the type's `icon` (or its `sprite`
## when `type_sprite` is on) instead of a file from `type_icon_dir`.
@export var types: TTypeSet
@export var type_sprite: bool = false
## The plate's inside, tinted with the type's colour (`EMPTY_FILL` for an empty slot).
@export var fill: CanvasItem
@export var category_badge: TextureRect
@export var category_icon_dir: String = "res://addons/tessera_pokebw2/art/bw2/ui/summary/categories/"
@export var effect_label: Label

var type_name: String = ""
var category: String = ""
var pp: int = 0
var max_pp: int = 0
## The move's accuracy, 0 when it never misses (or is unknown).
var accuracy: int = 0
## The move's base power (0 for none).
var power: int = 0
var _type_color: Color = Color.WHITE


func _ready() -> void:
	for label: Label in [name_label, type_label, pp_label]:
		if label != null:
			label.text = tr(StringName(label.text))
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	if cursor != null:
		cursor.visible = has_focus()
		focus_entered.connect(cursor.show)
		focus_exited.connect(cursor.hide)
	focus_entered.connect(_set_lit.bind(true))
	focus_exited.connect(_set_lit.bind(false))


func show_move(move_name: String, move_type: String, color: Color, move_pp: int, move_max_pp: int, enabled: bool,
		move_category: String = "") -> void:
	visible = true
	type_name = move_type
	category = move_category
	_type_color = color
	if category_badge != null:
		var path: String = category_icon_dir.path_join(move_category.to_lower() + ".png")
		category_badge.texture = load(path) as Texture2D if not move_category.is_empty() and ResourceLoader.exists(path) else null
	pp = move_pp
	max_pp = move_max_pp
	_set_lit(has_focus())
	disabled = not enabled
	if name_label != null:
		name_label.text = move_name
	_show_plate(type_name.to_lower() if not type_name.is_empty() else "normal")
	if type_badge != null:
		type_badge.visible = not type_name.is_empty()
		var type_icon: TextureRect = type_badge as TextureRect
		if type_icon != null:
			type_icon.texture = _type_texture(type_name)
			type_icon.visible = type_icon.texture != null
		else:
			type_badge.self_modulate = color
	if type_label != null:
		type_label.text = tr(StringName("BATTLE_TYPE_" + type_name.to_upper())) if not type_name.is_empty() else ""
		if type_label_colored:
			type_label.add_theme_color_override(&"font_color", color)
	if pp_label != null:
		pp_label.visible = max_pp > 0
		pp_label.text = tr(pp_text).format({"pp": pp, "max": max_pp})


func show_empty() -> void:
	visible = true
	disabled = true
	type_name = ""
	category = ""
	pp = 0
	max_pp = 0
	if category_badge != null:
		category_badge.texture = null
	if type_label != null:
		type_label.text = ""
	set_effect("")
	_set_lit(has_focus())
	_show_plate("none")
	if name_label != null:
		name_label.text = "-"
	if type_badge != null:
		type_badge.visible = false
	if pp_label != null:
		pp_label.visible = false


func _show_plate(kind: String) -> void:
	if plate_dir.is_empty():
		return
	if not ResourceLoader.exists(plate_dir.path_join("move_%s_normal.png" % kind)):
		kind = "normal"
	for state: StringName in STATES:
		if plate_on_focus_only and (state == &"normal" or state == &"disabled"):
			add_theme_stylebox_override(state, _faint_plate(kind))
			continue
		var box: StyleBoxTexture = _plate(kind, STATES[state])
		if box != null:
			add_theme_stylebox_override(state, box)


## The plate as a dark, see-through shape, behind a move that does not have the focus.
func _faint_plate(kind: String) -> StyleBox:
	var key: String = "faint:" + plate_dir + kind
	if _plates.has(key):
		return _plates[key]
	var base: StyleBoxTexture = _plate(kind, "normal")
	var faint: StyleBoxTexture = null
	if base != null:
		faint = base.duplicate() as StyleBoxTexture
		faint.modulate_color = FAINT_PLATE
	_plates[key] = faint
	if faint == null:
		return StyleBoxEmpty.new()
	return faint


func _plate(kind: String, state: String) -> StyleBoxTexture:
	var path: String = plate_dir.path_join("move_%s_%s.png" % [kind, state])
	if _plates.has(path):
		return _plates[path]
	var texture: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	var box: StyleBoxTexture = null
	if texture != null:
		box = StyleBoxTexture.new()
		box.texture = texture
	_plates[path] = box
	return box


func _type_texture(move_type: String) -> Texture2D:
	if types != null:
		return types.sprite(move_type) if type_sprite else types.icon(move_type)
	var path: String = type_icon_dir.path_join(move_type.to_lower() + ".png")
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Shows `text` under the name (how well the move works); empty hides it.
func set_effect(line: String) -> void:
	if effect_label != null:
		effect_label.text = line


func _set_lit(_on: bool) -> void:
	if fill != null:
		fill.self_modulate = _type_color if max_pp > 0 else EMPTY_FILL
