class_name TBagItemRow
extends Control
## One item of the bag's list: icon, name, how many and the registered mark. Clicking `button`
## chooses it.

signal chosen(row: TBagItemRow)

@export var button: BaseButton
@export var icon_rect: TextureRect
@export var name_label: Label
@export var count_label: Label
## Visible when the item is registered for quick use.
@export var registered_mark: CanvasItem
## Visible while the row is selected. Without it the screen's cursor marks the row.
@export var selected_frame: CanvasItem
## Visible while the row is not selected (a design whose selected look has its own texts).
@export var normal_frame: CanvasItem
## More labels that show the name and the quantity, as `name_label` and `count_label` (one set
## inside `normal_frame` and one inside `selected_frame`, each in its own colour).
@export var more_name_labels: Array[Label] = []
@export var more_count_labels: Array[Label] = []
## The quantity text, a translation key with {count}.
@export var count_key: String = "BAG_COUNT"

var item_id: StringName = &""
var item: TItem = null
var quantity: int = 0


func setup(id: StringName, value: TItem, amount: int, registered: bool) -> void:
	item_id = id
	item = value
	quantity = amount
	if icon_rect != null:
		icon_rect.texture = value.get_icon() if value != null else null
	var shown_name: String = value.display_name() if value != null else String(id)
	var names: Array[Label] = [name_label]
	names.append_array(more_name_labels)
	for label: Label in names:
		if label != null:
			label.text = shown_name
	var counts: Array[Label] = [count_label]
	counts.append_array(more_count_labels)
	for label: Label in counts:
		if label != null:
			label.text = tr(count_key).format({"count": amount})
			label.visible = value == null or value.countable
	if registered_mark != null:
		registered_mark.visible = registered
	set_selected(false)
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on
	if normal_frame != null:
		normal_frame.visible = not on


func _on_pressed() -> void:
	chosen.emit(self)
