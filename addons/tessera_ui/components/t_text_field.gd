class_name TTextField
extends VBoxContainer
## Labeled single-line text input with helper text and an error state. Setting [member error]
## to a non-empty string paints the field red and shows the message instead of the helper text.

signal text_changed(new_text: String)
signal text_submitted(submitted_text: String)

## Label shown above the field.
@export var label_text: String = "": set = set_label_text
## Current text of the field.
@export var text: String = "": set = set_text, get = get_text
## Hint shown while the field is empty.
@export var placeholder: String = "": set = set_placeholder
## Help shown under the field while there is no error.
@export var helper_text: String = "": set = set_helper_text
## Error message; empty means the field is valid.
@export var error: String = "": set = set_error

var line_edit: LineEdit
var field_row: HBoxContainer
var _label: Label
var _message: Label


func _init() -> void:
	add_theme_constant_override(&"separation", TTokens.SPACE_FIELD)
	_label = TUi.label("", TTokens.FIELD_LABEL)
	_label.visible = false
	add_child(_label)
	field_row = TUi.hbox(TTokens.SPACE_S)
	add_child(field_row)
	line_edit = LineEdit.new()
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_edit.custom_minimum_size.y = TTokens.TOUCH_MIN
	line_edit.text_changed.connect(func(t: String) -> void: text_changed.emit(t))
	line_edit.text_submitted.connect(func(t: String) -> void: text_submitted.emit(t))
	field_row.add_child(line_edit)
	_message = TUi.wrapped_label("", TTokens.CAPTION)
	_message.visible = false
	add_child(_message)


func set_label_text(value: String) -> void:
	label_text = value
	_label.text = value
	_label.visible = not value.is_empty()


func set_text(value: String) -> void:
	line_edit.text = value


func get_text() -> String:
	return line_edit.text


func set_placeholder(value: String) -> void:
	placeholder = value
	line_edit.placeholder_text = value


func set_helper_text(value: String) -> void:
	helper_text = value
	_refresh_message()


func set_error(value: String) -> void:
	error = value
	line_edit.theme_type_variation = TTokens.LINE_EDIT_ERROR if not value.is_empty() else &""
	_refresh_message()


func has_error() -> bool:
	return not error.is_empty()


func add_trailing(control: Control) -> Control:
	field_row.add_child(control)
	return control


func grab_field_focus() -> void:
	line_edit.grab_focus()
	line_edit.caret_column = line_edit.text.length()


func _refresh_message() -> void:
	var shown: String = error if not error.is_empty() else helper_text
	_message.text = shown
	_message.visible = not shown.is_empty()
	_message.theme_type_variation = TTokens.ERROR_TEXT if not error.is_empty() else TTokens.CAPTION
