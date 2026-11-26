class_name TNameInputBoard
extends Control
## The keys of one keyboard layout of the text entry screen. The scene places a holder per row of
## character keys and the special keys (delete, confirm, shift, space); the script fills the rows
## with the characters of the page shown. The screen moves the cursor by where the keys are, so
## they can be laid out in any way.

signal key_pressed(key: TNameInputKey)

## Where the character keys of each row are added, first row first. A page with more rows than
## holders shows only the first ones.
@export var rows: Array[Control] = []
## A character key; its root is a `TNameInputKey`.
@export var key_scene: PackedScene
## The special keys placed in the scene: `TNameInputKey`s whose kind is not `CHARACTER`. Shift
## keys are hidden on pages without shift rows.
@export var special_keys: Array[TNameInputKey] = []
## The part that slides away when another page of this same board is shown (the character keys).
## Keep it outside containers. Empty slides the whole board.
@export var sliding: CanvasItem

var character_keys: Array[TNameInputKey] = []


func _ready() -> void:
	for key: TNameInputKey in special_keys:
		if key != null:
			key.pressed.connect(_on_pressed.bind(key))


func show_page(page: TNameInputPage, shifted: bool) -> void:
	character_keys.clear()
	for index: int in rows.size():
		var holder: Control = rows[index]
		if holder == null:
			continue
		var line: String = page.row(index, shifted)
		var row_keys: Array[TNameInputKey] = _keys_in(holder)
		while row_keys.size() > line.length():
			var extra: TNameInputKey = row_keys.pop_back()
			holder.remove_child(extra)
			extra.queue_free()
		while row_keys.size() < line.length():
			var key: TNameInputKey = key_scene.instantiate() as TNameInputKey if key_scene != null else null
			if key == null:
				break
			holder.add_child(key)
			key.pressed.connect(_on_pressed.bind(key))
			row_keys.append(key)
		for column: int in row_keys.size():
			row_keys[column].show_character(line[column])
			character_keys.append(row_keys[column])
		if holder is Container:
			holder.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for key: TNameInputKey in special_keys:
		if key != null and key.kind == TNameInputKey.Kind.SHIFT:
			key.visible = page.has_shift()


## Every key that can be pressed now: the character keys and the visible special keys.
func keys() -> Array[TNameInputKey]:
	var list: Array[TNameInputKey] = character_keys.duplicate()
	for key: TNameInputKey in special_keys:
		if key != null and key.visible:
			list.append(key)
	return list


func _keys_in(holder: Control) -> Array[TNameInputKey]:
	var list: Array[TNameInputKey] = []
	for child: Node in holder.get_children():
		var key: TNameInputKey = child as TNameInputKey
		if key != null and not key.is_queued_for_deletion():
			list.append(key)
	return list


func _on_pressed(key: TNameInputKey) -> void:
	key_pressed.emit(key)
