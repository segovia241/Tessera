class_name TOptionsScreen
extends TCursorScreen
## The player's options (screen id `options`). Built from what `TSettings` describes: a header per
## section and a row per option, of the scene of its kind. Changes apply at once. The scene is the
## design: restyle it, move its nodes or replace the row scenes without touching this script.

const SCREEN_ID: StringName = &"options"

## Where the section headers and the rows are added.
@export var rows: Container
## Shows the hint of the selected option.
@export var hint_label: Label
## The text shown in `hint_label` while the reset button is the selected item. Empty shows nothing.
@export var reset_hint_key: String = ""
## The text shown in `hint_label` while the back button is the selected item. Empty shows nothing.
@export var back_hint_key: String = ""
## Puts every option shown back to its default.
@export var reset_button: BaseButton
## Closes the screen.
@export var back_button: BaseButton
## Closes every open screen, back to the game. The `menu` action does the same when it is set.
@export var exit_button: BaseButton
## Shown only while the reset button is the selected item, instead of the cursor.
@export var reset_selected_frame: CanvasItem
## Shown only while the back button is the selected item, instead of the cursor.
@export var back_selected_frame: CanvasItem
## The header of a section; its root is a `TOptionSectionHeader`.
@export var section_scene: PackedScene
## The row of a `SLIDER` option; its root is a `TOptionRow`.
@export var slider_row_scene: PackedScene
## The row of a `TOGGLE` option; its root is a `TOptionRow`.
@export var toggle_row_scene: PackedScene
## The row of a `CHOICE` option; its root is a `TOptionRow`.
@export var choice_row_scene: PackedScene
## Show only these sections (ids), in the usual order. Empty shows every section.
@export var only_sections: Array[StringName] = []

var option_rows: Array[TOptionRow] = []


func _opened() -> void:
	TGameBoot.begin()
	if reset_button != null:
		reset_button.pressed.connect(reset_options)
	if back_button != null:
		back_button.pressed.connect(close)
	if exit_button != null:
		exit_button.pressed.connect(TGameScreens.close_menus)
	rebuild()


func _action(action_name: StringName) -> bool:
	if action_name == &"menu" and exit_button != null:
		TGameScreens.close_menus()
		return true
	return super._action(action_name)


func _closing() -> void:
	TSettings.save_user()


## Builds the headers and rows again from the described options.
func rebuild() -> void:
	option_rows.clear()
	var list: Array[Control] = []
	if rows != null:
		for child: Node in rows.get_children():
			rows.remove_child(child)
			child.queue_free()
		for section: TSettings.OptionSection in TSettings.sections():
			if not only_sections.is_empty() and not only_sections.has(section.id):
				continue
			_add_header(section)
			for option: TSettings.Option in TSettings.options(section.id):
				var row: TOptionRow = _add_row(option)
				if row != null:
					option_rows.append(row)
					list.append(row)
	if reset_button != null:
		list.append(reset_button)
	if back_button != null:
		list.append(back_button)
	set_items(list, 0)
	_selection_changed()


func row_of(key: StringName) -> TOptionRow:
	for row: TOptionRow in option_rows:
		if row.option != null and row.option.key == key:
			return row
	return null


func reset_options() -> void:
	TSettings.reset_described()


func _selection_changed() -> void:
	if hint_label == null:
		return
	var item: Control = selected_item()
	var row: TOptionRow = item as TOptionRow
	if row != null and row.option != null:
		hint_label.text = row.option.hint_key
	elif item != null and item == reset_button:
		hint_label.text = reset_hint_key
	elif item != null and item == back_button:
		hint_label.text = back_hint_key
	else:
		hint_label.text = ""


func _item_selected(item: Control, on: bool) -> void:
	var row: TOptionRow = item as TOptionRow
	if row != null:
		row.set_selected(on)
	elif item == reset_button and reset_selected_frame != null:
		reset_selected_frame.visible = on
	elif item == back_button and back_selected_frame != null:
		back_selected_frame.visible = on


func _shows_cursor(item: Control) -> bool:
	var row: TOptionRow = item as TOptionRow
	if row != null:
		return row.selected_frame == null
	if item == reset_button:
		return reset_selected_frame == null
	if item == back_button:
		return back_selected_frame == null
	return true


func _item_adjust(item: Control, direction: int) -> bool:
	var row: TOptionRow = item as TOptionRow
	if row == null:
		return false
	row.adjust(direction)
	return true


func _item_activate(item: Control) -> void:
	var row: TOptionRow = item as TOptionRow
	if row != null:
		row.activate()
		return
	super._item_activate(item)


func _add_header(section: TSettings.OptionSection) -> void:
	var header: TOptionSectionHeader = section_scene.instantiate() as TOptionSectionHeader if section_scene != null else null
	if header == null:
		return
	rows.add_child(header)
	header.setup(section)


func _add_row(option: TSettings.Option) -> TOptionRow:
	var packed: PackedScene = _scene_of(option.kind)
	var row: TOptionRow = packed.instantiate() as TOptionRow if packed != null else null
	if row == null:
		return null
	rows.add_child(row)
	row.setup(option)
	return row


func _scene_of(kind: TSettings.Kind) -> PackedScene:
	match kind:
		TSettings.Kind.SLIDER:
			return slider_row_scene
		TSettings.Kind.CHOICE:
			return choice_row_scene
		_:
			return toggle_row_scene
