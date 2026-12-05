class_name TKuroniaPlaceInfo
extends Control
## Where the player is, for the pause menu: the name of the place of the current map
## (`TPlaceName.last_key`) and its picture. The scene's own text and picture stay when the map has
## no place name or the place has no picture.

@export var name_label: Label
@export var picture: TextureRect
## Pictures by place name key (a map's `place_name_key`).
@export var pictures: Dictionary[StringName, Texture2D] = {}


func _ready() -> void:
	refresh()


func refresh() -> void:
	var key: StringName = TPlaceName.last_key
	if key == &"":
		return
	if name_label != null:
		name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		name_label.text = TranslationServer.translate(key)
	if picture != null and pictures.has(key):
		picture.texture = pictures[key]
