class_name TBattleSpriteProvider
extends Resource
## Where battle sprites come from. By default it looks for `<front_dir>/<species id>.<extension>`
## (and `back_dir`, plus `_shiny` variants) and falls back to the neutral placeholder silhouettes,
## tinted per species so different Pokémon can be told apart. Extend it and override `texture` to
## use another source (animated sheets, a Dex, downloaded art).

@export_dir var front_dir: String = ""
@export_dir var back_dir: String = ""
@export var extension: String = "png"
@export var placeholder_front: Texture2D
@export var placeholder_back: Texture2D
## Tint the placeholder with a color derived from the species id.
@export var tint_placeholders: bool = true

var _cache: Dictionary[String, Texture2D] = {}


func texture(species_id: String, back: bool, shiny: bool = false) -> Texture2D:
	var key: String = ("b:" if back else "f:") + ("s:" if shiny else "") + species_id
	if _cache.has(key):
		return _cache[key]
	var found: Texture2D = _load(back_dir if back else front_dir, species_id, shiny)
	if found == null:
		found = placeholder_back if back else placeholder_front
	_cache[key] = found
	return found


func is_placeholder(value: Texture2D) -> bool:
	return value != null and (value == placeholder_front or value == placeholder_back)


func tint(species_id: String, value: Texture2D) -> Color:
	if not tint_placeholders or not is_placeholder(value) or species_id.is_empty():
		return Color.WHITE
	var hue: float = float(species_id.hash() & 0xffff) / 65535.0
	return Color.from_hsv(hue, 0.35, 1.0)


func clear_cache() -> void:
	_cache.clear()


func _load(dir: String, species_id: String, shiny: bool) -> Texture2D:
	if dir.is_empty() or species_id.is_empty():
		return null
	if shiny:
		var shiny_path: String = dir.path_join(species_id + "_shiny." + extension)
		if ResourceLoader.exists(shiny_path):
			return load(shiny_path) as Texture2D
	var path: String = dir.path_join(species_id + "." + extension)
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func to_id(text: String) -> String:
	var result: String = ""
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		if (code >= 97 and code <= 122) or (code >= 48 and code <= 57):
			result += char(code)
		elif code >= 65 and code <= 90:
			result += char(code + 32)
	return result
