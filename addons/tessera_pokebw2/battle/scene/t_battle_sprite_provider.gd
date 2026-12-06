class_name TBattleSpriteProvider
extends Resource
## Where battle sprites come from. `sheet` looks, in order, for an animated sheet in
## `animated_dirs` (`<dir>/<species id>/front.png`, `back.png`, `_shiny`, `_female`, with the
## `front.json` / `back.json` timelines, see `TSpeciesSheets`), then for a still image
## `<front_dir or back_dir>/<species id>.<extension>` (and `_shiny`), and falls back to the
## placeholders: the module's provider (`sprite_provider.tres`) uses Black 2 / White 2's "?" Pokémon
## (pokebw2's `res/pokemon/none`, `art/bw2/pokemon/unknown/`, `tools/pokebw2/import_unknown_species.py`),
## untinted; with `tint_placeholders` a neutral silhouette (`art/placeholder_*.svg`) can be tinted per
## species so different Pokémon can be told apart. Species
## names may carry a form (`Charizard-Mega-X`, `Charizard-Gmax`): their own id is tried first, then
## the base species. Each sheet is read once and cached. Extend it and override `sheet` to use
## another source.

## Folders with one folder of animated sheets per species id, tried in order. The default lists the
## Pokémon template's folder as a game project has it and as it is inside Tessera.
@export var animated_dirs: PackedStringArray = PackedStringArray()
## Folders with menu icons (`<species id>.png`), tried in order.
@export var icon_dirs: PackedStringArray = PackedStringArray()
## Frames an icon file holds side by side. 2: two frames that alternate, as B2W2's. 1: a still
## icon, the whole file, of any size. 0: told by the file's shape, two frames when it is exactly
## twice as wide as tall and a still icon otherwise.
@export_range(0, 2) var icon_frames: int = 0
## Cell size of animated sheets without a `.json` timeline.
@export var animated_frame_size: int = TSpeciesSheet.DEFAULT_FRAME_SIZE
@export var use_animated: bool = true
@export_dir var front_dir: String = ""
@export_dir var back_dir: String = ""
@export var extension: String = "png"
@export var placeholder_front: Texture2D
@export var placeholder_back: Texture2D
## Tint the placeholder with a color derived from the species id.
@export var tint_placeholders: bool = true

var _sheets: Dictionary[String, TSpeciesSheet] = {}
var _by_path: Dictionary[String, TSpeciesSheet] = {}
var _icons: Dictionary[String, Texture2D] = {}
var _stills: Dictionary[String, Texture2D] = {}


## The sheet for a species (a Showdown name or id) seen from the back (`back`, the near side) or the
## front. Never null: without art it is the placeholder's still sheet.
func sheet(species: String, back: bool, shiny: bool = false, female: bool = false) -> TSpeciesSheet:
	var key: String = ("b:" if back else "f:") + ("s:" if shiny else "") + ("F:" if female else "") + species
	if _sheets.has(key):
		return _sheets[key]
	var found: TSpeciesSheet = null
	if use_animated:
		for dir: String in animated_dirs:
			var path: String = TSpeciesSheets.sheet_path(dir, species, back, shiny, female)
			if not path.is_empty():
				found = _animated(path)
				if found != null:
					break
	if found == null:
		var still_texture: Texture2D = _load(back_dir if back else front_dir, TSpeciesSheets.sprite_id(species), shiny)
		if still_texture == null and species.contains("-"):
			still_texture = _load(back_dir if back else front_dir, TSpeciesSheets.sprite_id(species.get_slice("-", 0)), shiny)
		if still_texture == null:
			still_texture = placeholder_back if back else placeholder_front
		found = _still(still_texture)
	_sheets[key] = found
	return found


## True when the species (with its form) has art of its own, not its base species' or a placeholder.
func has_own_sheet(species: String, back: bool) -> bool:
	if use_animated:
		for dir: String in animated_dirs:
			if ResourceLoader.exists(dir.path_join(TSpeciesSheets.sprite_id(species)).path_join("back.png" if back else "front.png")):
				return true
	return _load(back_dir if back else front_dir, TSpeciesSheets.sprite_id(species), false) != null


## The texture of the species' sheet (for animated sheets, the whole grid).
func texture(species: String, back: bool, shiny: bool = false) -> Texture2D:
	return sheet(species, back, shiny).texture


## One still image for menus: the first frame of an animated sheet cut to its used box, or the
## still texture.
func still(species: String, back: bool, shiny: bool = false, female: bool = false) -> Texture2D:
	var found: TSpeciesSheet = sheet(species, back, shiny, female)
	if not found.animated:
		return found.texture
	var key: String = str(found.get_instance_id())
	if _stills.has(key):
		return _stills[key]
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = found.texture
	var cell: Rect2 = found.frame_rect(0)
	atlas.region = Rect2(cell.position + Vector2(found.used.position), Vector2(found.used.size))
	_stills[key] = atlas
	return atlas


const PLACEHOLDER_ICON: String = "res://addons/tessera_pokebw2/art/bw2/pokemon/unknown/icon.png"


## The menu icon of a species, else Black 2 / White 2's "?" icon (its first frame; two frames like a
## species' icon): menus show an icon for every Pokémon, never a battle sprite instead.
func icon_or_placeholder(species: String, shiny: bool = false, female: bool = false) -> Texture2D:
	var found: Texture2D = icon(species, shiny, female)
	if found != null:
		return found
	if _placeholder_icon == null and ResourceLoader.exists(PLACEHOLDER_ICON):
		var whole: Texture2D = load(PLACEHOLDER_ICON) as Texture2D
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = whole
		atlas.region = Rect2(0.0, 0.0, float(whole.get_height()), float(whole.get_height()))
		_placeholder_icon = atlas
	return _placeholder_icon


var _placeholder_icon: AtlasTexture = null


## The menu icon of a species (its first frame), or null when there is none.
func icon(species: String, shiny: bool = false, female: bool = false) -> Texture2D:
	var key: String = ("s:" if shiny else "") + ("F:" if female else "") + species
	if _icons.has(key):
		return _icons[key]
	var found: Texture2D = null
	for dir: String in icon_dirs:
		var path: String = TSpeciesSheets.icon_path(dir, species, shiny, female)
		if path.is_empty():
			continue
		var whole: Texture2D = load(path) as Texture2D
		if whole == null:
			continue
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = whole
		atlas.region = Rect2(Vector2.ZERO, Vector2(floorf(float(whole.get_width()) / float(icon_frame_count(whole))), float(whole.get_height())))
		found = atlas
		break
	_icons[key] = found
	return found


## How many frames an icon file holds (`icon_frames`): 1 or 2.
func icon_frame_count(whole: Texture2D) -> int:
	if whole == null:
		return 1
	if icon_frames == 0:
		return 2 if whole.get_width() == whole.get_height() * 2 else 1
	return clampi(icon_frames, 1, 2)


func is_placeholder(value: Texture2D) -> bool:
	return value != null and (value == placeholder_front or value == placeholder_back)


func tint(species_id: String, value: Texture2D) -> Color:
	if not tint_placeholders or not is_placeholder(value) or species_id.is_empty():
		return Color.WHITE
	var hue: float = float(species_id.hash() & 0xffff) / 65535.0
	return Color.from_hsv(hue, 0.35, 1.0)


func clear_cache() -> void:
	_sheets.clear()
	_by_path.clear()
	_icons.clear()
	_stills.clear()


func _animated(path: String) -> TSpeciesSheet:
	if _by_path.has(path):
		return _by_path[path]
	var found: TSpeciesSheet = TSpeciesSheets.load_sheet(path, animated_frame_size)
	if found != null:
		_by_path[path] = found
	return found


func _still(value: Texture2D) -> TSpeciesSheet:
	var path: String = "still:" + (value.resource_path if value != null else "")
	if value != null and value.resource_path.is_empty():
		path = "still:" + str(value.get_instance_id())
	if _by_path.has(path):
		return _by_path[path]
	var found: TSpeciesSheet = TSpeciesSheet.still(value)
	_by_path[path] = found
	return found


func _load(dir: String, species_id: String, shiny: bool) -> Texture2D:
	if dir.is_empty() or species_id.is_empty():
		return null
	for suffix: String in (["_shiny", ""] if shiny else ["", "_shiny"]):
		var path: String = dir.path_join(species_id + suffix + "." + extension)
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


static func to_id(text: String) -> String:
	return TSpeciesSheets.sprite_id(text)
