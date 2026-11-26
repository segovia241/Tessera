class_name TStartMenuEntryRow
extends Control
## One entry of the in-game menu: its title (and icon when the scene has one). Clicking `button`
## chooses it.

signal chosen(row: TStartMenuEntryRow)

@export var button: Button
@export var title_label: Label
@export var icon_rect: TextureRect
## Visible while the entry is selected. Without it the menu's cursor marks the entry.
@export var selected_frame: CanvasItem
## Shown and hidden a few times when the entry is chosen, before its screen opens.
@export var blink_frame: CanvasItem
@export var blink_count: int = 2
@export var blink_seconds: float = 0.06

var entry: TStartMenu.Entry = null


func setup(value: TStartMenu.Entry) -> void:
	entry = value
	if title_label != null:
		title_label.text = value.title_key
	if icon_rect != null:
		icon_rect.texture = load(value.icon) as Texture2D if not value.icon.is_empty() and ResourceLoader.exists(value.icon) else null
		icon_rect.visible = icon_rect.texture != null
	if button != null and not button.pressed.is_connected(_on_pressed):
		button.pressed.connect(_on_pressed)


func set_selected(on: bool) -> void:
	if selected_frame != null:
		selected_frame.visible = on


## Blinks `blink_frame`; returns at once when there is none.
func blink() -> void:
	if blink_frame == null or blink_count <= 0 or not is_inside_tree():
		return
	for i: int in blink_count:
		blink_frame.visible = true
		await get_tree().create_timer(blink_seconds).timeout
		blink_frame.visible = false
		await get_tree().create_timer(blink_seconds).timeout


func _on_pressed() -> void:
	chosen.emit(self)
