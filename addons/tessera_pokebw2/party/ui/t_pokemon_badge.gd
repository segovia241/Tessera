class_name TPokemonBadge
extends Control
## A small labelled picture picked by a key: a type, a move category, a status. It shows the
## texture of `textures` for the key; a key without one shows `fallback` with the name as text.

## The textures by key.
@export var textures: TPartyTextureSet
@export var texture_rect: TextureRect
## Shown instead of the texture for a key that has none.
@export var fallback: Control
@export var fallback_label: Label
## Colors of the fallback by key.
@export var fallback_colors: Dictionary[String, Color] = {}

var key: String = ""


## Shows `value`; `text` is what the fallback says.
func show_key(value: String, text: String = "") -> void:
	key = value.to_lower()
	var found: Texture2D = textures.find(key) if textures != null and not key.is_empty() else null
	if texture_rect != null:
		texture_rect.texture = found
		texture_rect.visible = found != null
	if fallback != null:
		fallback.visible = found == null and not key.is_empty()
		fallback.self_modulate = fallback_colors.get(key, Color.WHITE)
	if fallback_label != null:
		fallback_label.text = text


func show_type(type_name: String) -> void:
	show_key(type_name, TPokemonText.type_name(type_name))


func show_category(category_name: String) -> void:
	show_key(category_name, TPokemonText.category_name(category_name))
