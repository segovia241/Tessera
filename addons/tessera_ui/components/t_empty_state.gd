class_name TEmptyState
extends VBoxContainer
## Friendly placeholder for empty lists and areas: a big icon in a soft circle, a title, a short
## message and an optional call-to-action button.

signal action_pressed

## [TIcons] name of the illustration.
@export var icon_name: StringName = &"tiles": set = set_icon_name
## Headline.
@export var title: String = "": set = set_title
## Explanation under the headline.
@export var message: String = "": set = set_message
## Label of the action button; the button is hidden when empty.
@export var action_text: String = "": set = set_action_text

var action_button: Button
var _badge: PanelContainer
var _icon: TextureRect
var _title_label: Label
var _message_label: Label


func _init() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", TTokens.SPACE_M)
	_badge = PanelContainer.new()
	_badge.theme_type_variation = TTokens.ICON_BADGE
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_badge)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.custom_minimum_size = Vector2(TTokens.ICON_SIZE_LARGE, TTokens.ICON_SIZE_LARGE)
	_badge.add_child(_icon)
	add_child(_spacer(TTokens.SPACE_XS))
	_title_label = TUi.label("", TTokens.SUBTITLE)
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title_label)
	_message_label = TUi.wrapped_label("", TTokens.SECONDARY_TEXT)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.custom_minimum_size.x = 260
	_message_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_message_label)
	add_child(_spacer(TTokens.SPACE_S))
	action_button = TUi.button("", TTokens.PRIMARY_BUTTON, &"plus")
	action_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	action_button.visible = false
	action_button.pressed.connect(func() -> void: action_pressed.emit())
	add_child(action_button)
	set_icon_name(icon_name)


func _spacer(h: int) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func set_icon_name(value: StringName) -> void:
	icon_name = value
	_icon.texture = TIcons.texture(value, TTokens.ICON_SIZE_LARGE)


func set_title(value: String) -> void:
	title = value
	_title_label.text = value


func set_message(value: String) -> void:
	message = value
	_message_label.text = value
	_message_label.visible = not value.is_empty()
	_message_label.custom_minimum_size.x = minf(360.0, maxf(200.0, tr(value).length() * 7.5))


func set_action_text(value: String) -> void:
	action_text = value
	action_button.text = value
	action_button.visible = not value.is_empty()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _icon != null:
		_icon.self_modulate = get_theme_color(&"accent_text", TTokens.COLORS_TYPE)
	elif what == NOTIFICATION_TRANSLATION_CHANGED and _message_label != null:
		set_message(message)
