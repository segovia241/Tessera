class_name TKuroniaLocaleTexture
extends TextureRect
## A picture that changes with the game's language: a drawn word such as the HP bar's "HP" / "PS".

## Textures by language code (`en`, `es`).
@export var textures: Dictionary[String, Texture2D] = {}
## The texture of a language that `textures` does not list.
@export var fallback: Texture2D


func _ready() -> void:
	apply()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		apply()


func apply() -> void:
	var language: String = TranslationServer.get_locale().left(2)
	texture = textures.get(language, fallback) as Texture2D
