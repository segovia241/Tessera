class_name TBattleMoveButton
extends Button
## One move of the move menu: name, type badge and PP on Black 2 / White 2's move plate in the move
## type's colour (`plate_dir`/move_<type>_<state>.png, tools/pokebw2/import_battle_ui.py; move_none
## for an empty slot). A `type_badge` that is a TextureRect shows the type's icon from
## `type_icon_dir`; any other control is tinted with the style's type colour.

const STATES: Dictionary[StringName, String] = {&"normal": "normal", &"hover": "lit", &"focus": "lit",
	&"pressed": "pressed", &"hover_pressed": "pressed", &"disabled": "disabled"}

static var _plates: Dictionary[String, StyleBoxTexture] = {}

@export var plate_dir: String = "res://addons/tessera_pokebw2/battle/scene/art/bw2/"
@export var type_icon_dir: String = "res://addons/tessera_pokebw2/art/bw2/ui/summary/types/"
@export var name_label: Label
@export var type_badge: Control
@export var type_label: Label
@export var pp_label: Label
## What the PP label says, `{pp}` and `{max}` replaced (a translation key or the text itself).
@export var pp_text: String = "BATTLE_PP"


func _ready() -> void:
	for label: Label in [name_label, type_label, pp_label]:
		if label != null:
			label.text = tr(StringName(label.text))
			label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func show_move(move_name: String, type_name: String, color: Color, pp: int, max_pp: int, enabled: bool) -> void:
	visible = true
	disabled = not enabled
	if name_label != null:
		name_label.text = move_name
	_show_plate(type_name.to_lower() if not type_name.is_empty() else "normal")
	if type_badge != null:
		type_badge.visible = not type_name.is_empty()
		var type_icon: TextureRect = type_badge as TextureRect
		if type_icon != null:
			var path: String = type_icon_dir.path_join(type_name.to_lower() + ".png")
			type_icon.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
			type_icon.visible = type_icon.texture != null
		else:
			type_badge.self_modulate = color
	if type_label != null and not type_name.is_empty():
		type_label.text = tr(StringName("BATTLE_TYPE_" + type_name.to_upper()))
	if pp_label != null:
		pp_label.visible = max_pp > 0
		pp_label.text = tr(pp_text).format({"pp": pp, "max": max_pp})


func show_empty() -> void:
	visible = true
	disabled = true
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
		var box: StyleBoxTexture = _plate(kind, STATES[state])
		if box != null:
			add_theme_stylebox_override(state, box)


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
