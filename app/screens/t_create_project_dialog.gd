class_name TCreateProjectDialog
extends TDialog
## Asks for the name, folder, game resolution, how the game is drawn (sharp at the screen's resolution
## or in big game pixels) and (when modules add templates) the template of a new project.

signal create_requested(project_name: String, parent_dir: String, template_id: StringName, size: Vector2i, draw_mode: TProjectService.DrawMode)

const BASE_TEMPLATE_ID: StringName = &"basic"
const DRAW_HINTS: PackedStringArray = ["APP_NEW_DRAW_HD_HINT", "APP_NEW_DRAW_PIXEL_HINT"]

var name_field: TTextField
var folder_field: TTextField
var width_field: TTextField
var height_field: TTextField
var template_picker: TSegmented
## HD (the default) or pixel drawing, in the order of `TProjectService.DrawMode`.
var draw_picker: TSegmented
var _draw_caption: Label
var create_button: Button
var service: TProjectService
var template_ids: Array[StringName] = [BASE_TEMPLATE_ID]
var _template_caption: Label
var _template_descriptions: Array[String] = ["APP_NEW_TEMPLATE_BASIC_HINT"]
var _preview: Label
## The folder button (on a phone, once shared folders can be reached).
var browse_button: TIconButton
## Shown on a phone that has not allowed access to shared folders: projects would stay in the app's
## own folder, out of the user's reach, and a button asks for the permission.
var storage_notice: Control
var _private_dir: String = ""


func _init(p_service: TProjectService = null, default_dir: String = "", templates: Array[Dictionary] = []) -> void:
	super()
	service = p_service if p_service != null else TProjectService.new()
	title = "APP_PROJECTS_NEW"
	name_field = TTextField.new()
	name_field.label_text = "APP_NEW_NAME"
	name_field.placeholder = "APP_NEW_DEFAULT_NAME"
	name_field.text = _unique_name(tr("APP_NEW_DEFAULT_NAME"), default_dir)
	name_field.text_changed.connect(_on_changed.unbind(1))
	name_field.text_submitted.connect(_on_submit.unbind(1))
	content.add_child(name_field)
	folder_field = TTextField.new()
	folder_field.label_text = "APP_NEW_LOCATION"
	folder_field.text = default_dir
	folder_field.text_changed.connect(_on_changed.unbind(1))
	browse_button = TIconButton.new(&"folder", "APP_NEW_CHOOSE_FOLDER")
	browse_button.theme_type_variation = TTokens.ICON_BUTTON
	browse_button.pressed.connect(_browse)
	folder_field.add_trailing(browse_button)
	content.add_child(folder_field)
	storage_notice = TUi.hbox(TTokens.SPACE_S)
	var notice: Label = TUi.wrapped_label("APP_STORAGE_NOTICE", TTokens.CAPTION)
	notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	storage_notice.add_child(notice)
	var allow: Button = TUi.button("APP_STORAGE_ALLOW", TTokens.SECONDARY_BUTTON, &"folder")
	allow.pressed.connect(TStorageAccess.request)
	storage_notice.add_child(allow)
	content.add_child(storage_notice)
	_private_dir = default_dir
	_update_storage()
	var size_row: HBoxContainer = TUi.hbox()
	width_field = _size_field("APP_NEW_WIDTH", TProjectService.DEFAULT_SIZE.x)
	height_field = _size_field("APP_NEW_HEIGHT", TProjectService.DEFAULT_SIZE.y)
	size_row.add_child(width_field)
	size_row.add_child(height_field)
	content.add_child(size_row)
	content.add_child(TUi.wrapped_label("APP_NEW_SIZE_HINT", TTokens.CAPTION))
	var draw_box: VBoxContainer = TUi.vbox(6)
	draw_box.add_child(TUi.label("APP_NEW_DRAW", TTokens.FIELD_LABEL))
	draw_picker = TSegmented.new()
	draw_picker.options = PackedStringArray(["APP_NEW_DRAW_HD", "APP_NEW_DRAW_PIXEL"])
	draw_picker.selected = int(TProjectService.DrawMode.HD)
	draw_picker.selected_changed.connect(_on_draw_changed)
	draw_box.add_child(draw_picker)
	_draw_caption = TUi.wrapped_label(DRAW_HINTS[draw_picker.selected], TTokens.CAPTION)
	draw_box.add_child(_draw_caption)
	content.add_child(draw_box)
	if not templates.is_empty():
		var box: VBoxContainer = TUi.vbox(6)
		box.add_child(TUi.label("APP_NEW_TEMPLATE", TTokens.FIELD_LABEL))
		var names: PackedStringArray = PackedStringArray(["APP_NEW_TEMPLATE_BASIC"])
		for t: Dictionary in templates:
			template_ids.append(StringName(t.get("id", "")))
			names.append(String(t.get("name", "APP_NEW_TEMPLATE")))
			_template_descriptions.append(String(t.get("description", "")))
		template_picker = TSegmented.new()
		template_picker.wrap_options = true
		template_picker.options = names
		template_picker.selected_changed.connect(_on_template_changed)
		box.add_child(template_picker)
		_template_caption = TUi.wrapped_label(_template_descriptions[0], TTokens.CAPTION)
		box.add_child(_template_caption)
		content.add_child(box)
	_preview = TUi.wrapped_label("", TTokens.CAPTION)
	content.add_child(_preview)
	add_action("UI_CANCEL", TTokens.FLAT_BUTTON, true)
	create_button = add_action("APP_PROJECTS_CREATE", TTokens.PRIMARY_BUTTON)
	create_button.pressed.connect(_on_submit)
	initial_focus = name_field.line_edit
	_on_changed()


func selected_template() -> StringName:
	return template_ids[template_picker.selected] if template_picker != null else BASE_TEMPLATE_ID


func selected_draw_mode() -> TProjectService.DrawMode:
	return draw_picker.selected as TProjectService.DrawMode


func selected_size() -> Vector2i:
	return Vector2i(width_field.text.strip_edges().to_int(), height_field.text.strip_edges().to_int())


func _size_field(label: String, value: int) -> TTextField:
	var field: TTextField = TTextField.new()
	field.label_text = label
	field.text = str(value)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(_on_changed.unbind(1))
	field.text_submitted.connect(_on_submit.unbind(1))
	return field


func _unique_name(base: String, dir: String) -> String:
	if dir.is_empty() or not DirAccess.dir_exists_absolute(dir.path_join(base)):
		return base
	var n: int = 2
	while DirAccess.dir_exists_absolute(dir.path_join("%s %d" % [base, n])):
		n += 1
	return "%s %d" % [base, n]


func _on_draw_changed(index: int) -> void:
	_draw_caption.text = DRAW_HINTS[index]


func _on_template_changed(index: int) -> void:
	_template_caption.text = _template_descriptions[index]


func _on_changed() -> void:
	name_field.error = ""
	folder_field.error = ""
	width_field.error = ""
	var project_name: String = name_field.text.strip_edges()
	if project_name.is_empty() or folder_field.text.strip_edges().is_empty():
		_preview.text = ""
	else:
		_preview.text = tr("APP_NEW_PREVIEW").format({"path": TUi.pretty_path(service.destination_for(project_name, folder_field.text.strip_edges()))})


func validate() -> bool:
	name_field.error = service.validate_name(name_field.text)
	if name_field.has_error():
		return false
	folder_field.error = service.validate_destination(name_field.text, folder_field.text.strip_edges())
	if folder_field.has_error():
		return false
	width_field.error = service.validate_size(selected_size())
	return not width_field.has_error()


func _on_submit() -> void:
	if not validate():
		return
	create_requested.emit(name_field.text.strip_edges(), folder_field.text.strip_edges(), selected_template(), selected_size(), selected_draw_mode())


## Shows the folder button and the permission notice as the platform allows; once the permission is
## given (Tessera comes back from Android's settings), the location moves to the shared folder.
func _update_storage() -> void:
	var shared: bool = TStorageAccess.has_shared_access()
	if browse_button != null:
		browse_button.visible = shared
	if storage_notice != null:
		storage_notice.visible = not shared
	if shared and TStorageAccess.asks() and folder_field != null and folder_field.text.strip_edges() == _private_dir:
		var moved: String = TProjectService.default_projects_dir()
		if moved != _private_dir:
			folder_field.text = moved
			_private_dir = moved
			_on_changed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		_update_storage()


func _browse() -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = not TProjectService.is_mobile()
	picker.title = tr("APP_NEW_PICK_TITLE")
	var start: String = folder_field.text.strip_edges()
	if DirAccess.dir_exists_absolute(start):
		picker.current_dir = start
	picker.dir_selected.connect(func(dir: String) -> void:
		folder_field.text = dir
		_on_changed())
	picker.visibility_changed.connect(func() -> void:
		if not picker.visible:
			picker.queue_free())
	add_child(picker)
	picker.popup_centered_ratio(0.95 if TProjectService.is_mobile() else 0.6)
