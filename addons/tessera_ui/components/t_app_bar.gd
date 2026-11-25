class_name TAppBar
extends PanelContainer
## Top bar of a screen: optional back button or logo, a title with subtitle, and action buttons on
## the right. Add actions with [method add_action] or [method add_control].

signal back_pressed

## Main text of the bar.
@export var title: String = "": set = set_title
## Smaller text under the title; hidden when empty.
@export var subtitle: String = "": set = set_subtitle
## Shows a back arrow at the left that emits [signal back_pressed].
@export var show_back: bool = false: set = set_show_back
## Shows the Tessera tile logo at the left (ignored while [member show_back] is on).
@export var show_logo: bool = false: set = set_show_logo

var actions: HBoxContainer
var back_button: TIconButton
var _logo: TextureRect
var _title_label: Label
var _subtitle_label: Label


func _init() -> void:
	theme_type_variation = TTokens.APP_BAR
	custom_minimum_size.y = 60
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_S)
	add_child(row)
	back_button = TIconButton.new(&"back", "UI_BACK")
	back_button.visible = false
	back_button.pressed.connect(func() -> void: back_pressed.emit())
	row.add_child(back_button)
	_logo = TextureRect.new()
	_logo.texture = TIcons.texture(&"tiles", 26)
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_logo.custom_minimum_size = Vector2(TTokens.TOUCH_MIN, TTokens.TOUCH_MIN)
	_logo.visible = false
	row.add_child(_logo)
	var titles: VBoxContainer = TUi.vbox(0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(titles)
	_title_label = TUi.label("", TTokens.APP_BAR_TITLE)
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title_label.custom_minimum_size.x = 60
	titles.add_child(_title_label)
	_subtitle_label = TUi.label("", TTokens.CAPTION)
	_subtitle_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_subtitle_label.custom_minimum_size.x = 60
	_subtitle_label.visible = false
	titles.add_child(_subtitle_label)
	actions = TUi.hbox(TTokens.SPACE_XS)
	actions.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(actions)


func set_title(value: String) -> void:
	title = value
	_title_label.text = value


func set_subtitle(value: String) -> void:
	subtitle = value
	_subtitle_label.text = value
	_subtitle_label.visible = not value.is_empty()


func set_show_back(value: bool) -> void:
	show_back = value
	back_button.visible = value
	_logo.visible = show_logo and not value


func set_show_logo(value: bool) -> void:
	show_logo = value
	_logo.visible = value and not show_back


func add_action(icon_name: StringName, tooltip: String) -> TIconButton:
	var b: TIconButton = TIconButton.new(icon_name, tooltip)
	actions.add_child(b)
	return b


func add_control(control: Control) -> Control:
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	actions.add_child(control)
	return control


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _logo != null:
		_logo.self_modulate = get_theme_color(&"accent", TTokens.COLORS_TYPE)
