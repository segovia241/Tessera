class_name TOptionRow
extends Control
## One option on the options screen. The base of the rows of each kind (`TOptionRowSlider`,
## `TOptionRowToggle`, `TOptionRowChoice`): it shows the title and keeps the row up to date when
## the option changes anywhere. A row scene is free to lay its nodes out as it likes.

## Shows the option's name.
@export var title_label: Label
## Shown only while the row is the selected one (a highlighted frame). Optional: the screen's
## cursor already marks the selection.
@export var selected_frame: CanvasItem
## Controls that take the theme type variation `selected_variation` while the row is selected
## and their own otherwise (text that changes colour on the selected row).
@export var recolored: Array[Control] = []
## The theme type variation of the `recolored` controls while the row is selected.
@export var selected_variation: StringName = &""

var option: TSettings.Option = null
var is_selected: bool = false

var _variations: Dictionary[Control, StringName] = {}


func set_selected(on: bool) -> void:
	is_selected = on
	if selected_frame != null:
		selected_frame.visible = on
	if selected_variation == &"":
		return
	for node: Control in recolored:
		if node == null:
			continue
		if not _variations.has(node):
			_variations[node] = node.theme_type_variation
		node.theme_type_variation = selected_variation if on else _variations[node]


## The row shows the current value of `option`.
func _refresh() -> void:
	pass


## Left (-1) or right (1) on the row.
func adjust(_direction: int) -> void:
	pass


## Interact (A) on the row.
func activate() -> void:
	adjust(1)


func setup(shown: TSettings.Option) -> void:
	option = shown
	if title_label != null:
		title_label.text = shown.title_key
	set_selected(is_selected)
	_refresh()


func current() -> Variant:
	return TSettings.value(option.key) if option != null else null


func _enter_tree() -> void:
	if not TSettings.events().changed.is_connected(_on_changed):
		TSettings.events().changed.connect(_on_changed)


func _exit_tree() -> void:
	if TSettings.events().changed.is_connected(_on_changed):
		TSettings.events().changed.disconnect(_on_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and option != null and is_node_ready():
		_refresh()


func _on_changed(key: StringName, _value: Variant) -> void:
	if option != null and key == option.key:
		_refresh()
