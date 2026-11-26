class_name TBagPocketTab
extends Control
## One pocket of the bag screen: its name, its icon (`TItemPocket.icon`) or its picture from a
## `TBagArt`, and a mark while it is the pocket shown. Clicking `button` shows that pocket.

signal chosen(tab: TBagPocketTab)

@export var button: BaseButton
@export var title_label: Label
@export var icon_rect: TextureRect
## Shows the pocket's picture from the bag screen's art.
@export var picture: TextureRect
## Visible while this is the pocket shown.
@export var current_frame: CanvasItem

var pocket: TItemPocket = null
var art: TBagArt = null
var is_current: bool = false
var is_hovered: bool = false


func setup(value: TItemPocket, pocket_art: TBagArt) -> void:
	pocket = value
	art = pocket_art
	if title_label != null:
		title_label.text = value.title_key
	if icon_rect != null:
		icon_rect.texture = value.icon
		icon_rect.visible = value.icon != null
	if button != null:
		if not button.pressed.is_connected(_on_pressed):
			button.pressed.connect(_on_pressed)
		if not button.mouse_entered.is_connected(_on_hover):
			button.mouse_entered.connect(_on_hover.bind(true))
			button.mouse_exited.connect(_on_hover.bind(false))
	_refresh()


func set_current(on: bool) -> void:
	is_current = on
	_refresh()


func _refresh() -> void:
	if current_frame != null:
		current_frame.visible = is_current
	if picture != null:
		picture.texture = art.picture(pocket.id, is_current, is_hovered) if art != null and pocket != null else null
		picture.visible = picture.texture != null


func _on_hover(on: bool) -> void:
	is_hovered = on
	_refresh()


func _on_pressed() -> void:
	chosen.emit(self)
