class_name TIconButton
extends Button
## Square icon-only button with a 44 px touch target. Set [member icon_name] to one of the
## [TIcons] names; the tooltip doubles as the accessible label.

## Name of the [TIcons] icon shown by the button.
@export var icon_name: StringName = &"": set = set_icon_name


func _init(p_icon_name: StringName = &"", p_tooltip: String = "") -> void:
	theme_type_variation = TTokens.ICON_BUTTON
	custom_minimum_size = Vector2(TTokens.TOUCH_MIN, TTokens.TOUCH_MIN)
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	focus_mode = Control.FOCUS_ALL
	tooltip_text = p_tooltip
	if p_icon_name != &"":
		set_icon_name(p_icon_name)


func set_icon_name(value: StringName) -> void:
	icon_name = value
	icon = TIcons.texture(value) if value != &"" else null
