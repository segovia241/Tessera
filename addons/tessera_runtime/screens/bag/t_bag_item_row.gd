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
	if name_label != null:
		name_label.text = value.display_name() if value != null else String(id)
	if count_label != null:
		count_label.text = tr(count_key).format({"count": amount})
		count_label.visible = value == null or value.countable
	if registered_mark != null:
		registered_mark.visible = registered
	set_selected(false)
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on


func _on_pressed() -> void:
	chosen.emit(self)
