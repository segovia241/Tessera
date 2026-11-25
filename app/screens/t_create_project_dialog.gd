class_name TCreateProjectDialog
extends TDialog
## Asks for the name, folder, game resolution and (when modules add templates) the template of a new
## project.

signal create_requested(project_name: String, parent_dir: String, template_id: StringName, size: Vector2i)

const BASE_TEMPLATE_ID: StringName = &"basic"

var name_field: TTextField
var folder_field: TTextField
var width_field: TTextField
var height_field: TTextField
var template_picker: TSegmented
var create_button: Button
var service: TProjectService
var template_ids: Array[StringName] = [BASE_TEMPLATE_ID]
var _template_caption: Label
var _template_descriptions: Array[String] = ["APP_NEW_TEMPLATE_BASIC_HINT"]
var _preview: Label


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
	if not TProjectService.is_mobile():
		var browse: TIconButton = TIconButton.new(&"folder", "APP_NEW_CHOOSE_FOLDER")
		browse.theme_type_variation = TTokens.ICON_BUTTON
		browse.pressed.connect(_browse)
		folder_field.add_trailing(browse)
	content.add_child(folder_field)
	var size_row: HBoxContainer = TUi.hbox()
	width_field = _size_field("APP_NEW_WIDTH", TProjectService.DEFAULT_SIZE.x)
	height_field = _size_field("APP_NEW_HEIGHT", TProjectService.DEFAULT_SIZE.y)
	size_row.add_child(width_field)
	size_row.add_child(height_field)
	content.add_child(size_row)
	content.add_child(TUi.wrapped_label("APP_NEW_SIZE_HINT", TTokens.CAPTION))
	if not templates.is_empty():
		var box: VBoxContainer = TUi.vbox(6)
		box.add_child(TUi.label("APP_NEW_TEMPLATE", TTokens.FIELD_LABEL))
		var names: PackedStringArray = PackedStringArray(["APP_NEW_TEMPLATE_BASIC"])
		for t: Dictionary in templates:
			template_ids.append(StringName(t.get("id", "")))
			names.append(String(t.get("name", "APP_NEW_TEMPLATE")))
			_template_descriptions.append(String(t.get("description", "")))
		template_picker = TSegmented.new()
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
	create_requested.emit(name_field.text.strip_edges(), folder_field.text.strip_edges(), selected_template(), selected_size())


func _browse() -> void:
	var picker: FileDialog = FileDialog.new()
	picker.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	picker.access = FileDialog.ACCESS_FILESYSTEM
	picker.use_native_dialog = true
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
	picker.popup_centered_ratio(0.6)
