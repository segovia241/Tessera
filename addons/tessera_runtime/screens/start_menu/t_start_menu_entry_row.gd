class_name TStartMenuEntryRow
extends PanelContainer
## One entry of the in-game menu: its title (and icon when the scene has one). Clicking `button`
## chooses it.

signal chosen(row: TStartMenuEntryRow)

@export var button: Button
@export var title_label: Label
@export var icon_rect: TextureRect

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


func _on_pressed() -> void:
	chosen.emit(self)
