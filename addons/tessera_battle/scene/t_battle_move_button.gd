class_name TBattleMoveButton
extends Button
## One move of the move menu: name, type badge (tinted with the style's type color) and PP.

@export var name_label: Label
@export var type_badge: Control
@export var type_label: Label
@export var pp_label: Label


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
	if type_badge != null:
		type_badge.visible = not type_name.is_empty()
		type_badge.self_modulate = color
	if type_label != null and not type_name.is_empty():
		type_label.text = tr(StringName("BATTLE_TYPE_" + type_name.to_upper()))
	if pp_label != null:
		pp_label.visible = max_pp > 0
		pp_label.text = tr(&"BATTLE_PP").format({"pp": pp, "max": max_pp})


func show_empty() -> void:
	visible = true
	disabled = true
	if name_label != null:
		name_label.text = "-"
	if type_badge != null:
		type_badge.visible = false
	if pp_label != null:
		pp_label.visible = false
