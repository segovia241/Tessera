class_name TProjectCard
extends TCard
## Card that shows one game project (avatar, name, folder and when it was last opened) with
## export and delete actions. Tapping the card emits [signal open_requested]. Under
## [constant COMPACT_WIDTH] the folder line is hidden to leave room for the name.

signal open_requested(path: String)
signal export_requested(path: String)
signal delete_requested(path: String)

const COMPACT_WIDTH: float = 340.0

var project_name: String = ""
var project_path: String = ""
var last_opened: int = 0

var _avatar: TAvatar
var _name_label: Label
var _path_label: Label
var _time_label: Label
var _export_button: TIconButton
var _delete_button: TIconButton


func _init() -> void:
	super()
	clickable = true
	custom_minimum_size.y = 96
	var row: HBoxContainer = TUi.hbox(TTokens.SPACE_M + 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_avatar = TAvatar.new()
	_avatar.side = 52
	row.add_child(_avatar)
	var texts: VBoxContainer = TUi.vbox(3)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_name_label = TUi.label("", TTokens.CARD_TITLE)
	_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.max_lines_visible = 2
	_name_label.custom_minimum_size.x = 60
	_name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	texts.add_child(_name_label)
	_path_label = TUi.label("", TTokens.CAPTION)
	_path_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_path_label.custom_minimum_size.x = 60
	_path_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	texts.add_child(_path_label)
	_time_label = TUi.label("", TTokens.CAPTION)
	_time_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_time_label.custom_minimum_size.x = 60
	texts.add_child(_time_label)
	var actions: HBoxContainer = TUi.hbox(0)
	actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(actions)
	_export_button = TIconButton.new(&"export", "UI_PROJECT_EXPORT")
	_export_button.pressed.connect(func() -> void: export_requested.emit(project_path))
	actions.add_child(_export_button)
	_delete_button = TIconButton.new(&"trash", "UI_PROJECT_DELETE")
	_delete_button.pressed.connect(func() -> void: delete_requested.emit(project_path))
	actions.add_child(_delete_button)
	pressed.connect(func() -> void: open_requested.emit(project_path))
	resized.connect(_update_compact)


func _update_compact() -> void:
	var compact: bool = size.x < COMPACT_WIDTH
	_path_label.visible = not compact
	_avatar.side = 44 if compact else 52


func set_project(p_name: String, p_path: String, p_last_opened: int) -> void:
	project_name = p_name
	project_path = p_path
	last_opened = p_last_opened
	_avatar.text = p_name
	_name_label.text = p_name
	_path_label.text = TUi.pretty_path(p_path)
	_path_label.tooltip_text = p_path
	_time_label.text = tr("UI_PROJECT_OPENED").format({"time": TUi.relative_time(p_last_opened)}) if p_last_opened > 0 \
		else tr("UI_PROJECT_NEVER_OPENED")
