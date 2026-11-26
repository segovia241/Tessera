class_name TPartyTextureSet
extends Resource
## Textures picked by a key: type badges by type id, balls by item id, status icons by status.
## Replace entries (or the whole resource on the component that uses it) to restyle them.

## Key (lowercase id) to texture.
@export var textures: Dictionary[String, Texture2D] = {}
## Shown for a key that has no texture.
@export var fallback: Texture2D


func has(key: String) -> bool:
	return textures.get(key.to_lower()) != null


func find(key: String) -> Texture2D:
	var found: Texture2D = textures.get(key.to_lower())
	return found if found != null else fallback
