class_name TListItem
extends TCard
## Row with an optional leading icon, a title, a subtitle and trailing controls. Clickable rows
## highlight on hover and emit [signal TCard.pressed].

## Main text of the row.
@export var title: String = "": set = set_title
## Secondary text under the title; hidden when empty.
@export var subtitle: String = "": set = set_subtitle
## [TIcons] name of the leading icon; hidden when empty.
@export var icon_name: StringName = &"": set = set_icon_name

var trailing: HBoxContainer
var _icon: TextureRect
var _title_label: Label
var _subtitle_label: Label


func _init() -> void:
	super()
	set_variations(TTokens.LIST_ITEM, TTokens.LIST_ITEM_HOVER, TTokens.LIST_ITEM_PRESSED)
	custom_minimum_size.y = TTokens.TOUCH_COMFORT + 8
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_icon = TextureRect.new()
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_icon.custom_minimum_size = Vector2(TTokens.ICON_SIZE, TTokens.ICON_SIZE)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.visible = false
	row.add_child(_icon)
	var texts: VBoxContainer = TUi.vbox(2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_title_label = TUi.label("", TTokens.BODY_STRONG)
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(_title_label)
	_subtitle_label = TUi.label("", TTokens.CAPTION)
	_subtitle_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_subtitle_label.visible = false
	texts.add_child(_subtitle_label)
	trailing = TUi.hbox(TTokens.SPACE_S)
	trailing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(trailing)


func set_title(value: String) -> void:
	title = value
	_title_label.text = value


func set_subtitle(value: String) -> void:
	subtitle = value
	_subtitle_label.text = value
	_subtitle_label.visible = not value.is_empty()


func set_icon_name(value: StringName) -> void:
	icon_name = value
	_icon.texture = TIcons.texture(value) if value != &"" else null
	_icon.visible = value != &""
	_tint_icon()


func add_trailing(control: Control) -> Control:
	trailing.add_child(control)
	return control


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_tint_icon()


func _tint_icon() -> void:
	if _icon != null and is_inside_tree():
		_icon.self_modulate = get_theme_color(&"text_2", TTokens.COLORS_TYPE)
