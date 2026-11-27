class_name TSpeciesSheets
extends RefCounted
## Where the species sheets of a folder are, a typed port of NoomEngine's `SpeciesSprites`.
##
## A sheet folder holds one folder per Showdown id (`pikachu/`, `charizardmegax/`, `charizardgmax/`)
## with `front.png`, `back.png`, their `_shiny`, `_female` and `_female_shiny` variants and the
## timelines `front.json` / `back.json`. An icon folder holds `<id>.png` (two square frames in a
## row) with the same suffixes. A species name with a form (`Charizard-Mega-X`) tries its own id,
## then the base species (`charizard`).


## Showdown's `toID`: lowercase letters and digits only (`Charizard-Mega-X` is `charizardmegax`).
static func sprite_id(species: String) -> String:
	var result: String = ""
	for i: int in species.length():
		var code: int = species.unicode_at(i)
		if (code >= 97 and code <= 122) or (code >= 48 and code <= 57):
			result += char(code)
		elif code >= 65 and code <= 90:
			result += char(code + 32)
	return result


## The ids tried for a species: its own, then the base species when the name has a form.
static func candidate_ids(species: String) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray([sprite_id(species)])
	if species.contains("-"):
		var base: String = sprite_id(species.get_slice("-", 0))
		if not base.is_empty() and not ids.has(base):
			ids.append(base)
	return ids


## The variants tried for a request, as (shiny, female) pairs: the one asked for, then the same
## colour with the other sex, then the other colour with the same sex, then the last one. A species
## drawn with only one sex, or with only its shiny, still shows that instead of nothing; colour
## goes first because a wrong colour shows more than a wrong sex.
static func variant_order(shiny: bool, female: bool) -> Array[Vector2i]:
	var s: int = int(shiny)
	var f: int = int(female)
	return [Vector2i(s, f), Vector2i(s, 1 - f), Vector2i(1 - s, f), Vector2i(1 - s, 1 - f)] as Array[Vector2i]


## The file suffix of a variant: `_female`, `_shiny`, `_female_shiny` or "".
static func variant_suffix(variant: Vector2i) -> String:
	return ("_female" if variant.y == 1 else "") + ("_shiny" if variant.x == 1 else "")


## The sheet of a species in `dir`, or "" when there is none: the variants in `variant_order`, for
## its id and then for the base species.
static func sheet_path(dir: String, species: String, back: bool, shiny: bool = false, female: bool = false) -> String:
	if dir.is_empty() or species.is_empty():
		return ""
	var side: String = "back" if back else "front"
	for id: String in candidate_ids(species):
		if id.is_empty():
			continue
		for variant: Vector2i in variant_order(shiny, female):
			var path: String = dir.path_join(id).path_join(side + variant_suffix(variant) + ".png")
			if ResourceLoader.exists(path):
				return path
	return ""


## The menu icon of a species in `dir`, or "": `<id><suffix>.png` in `variant_order`.
static func icon_path(dir: String, species: String, shiny: bool = false, female: bool = false) -> String:
	if dir.is_empty() or species.is_empty():
		return ""
	for id: String in candidate_ids(species):
		if id.is_empty():
			continue
		for variant: Vector2i in variant_order(shiny, female):
			var path: String = dir.path_join(id + variant_suffix(variant) + ".png")
			if ResourceLoader.exists(path):
				return path
	return ""


## The timeline file of a sheet: `front.json` for `front.png`, `front_shiny.png`, `front_female.png`.
static func meta_path(sheet: String) -> String:
	var side: String = sheet.get_file().get_basename().get_slice("_", 0)
	return sheet.get_base_dir().path_join(side + ".json")


## The parsed timeline of a sheet, or {} when it has none.
static func read_meta(sheet: String) -> Dictionary:
	if sheet.is_empty():
		return {}
	var path: String = meta_path(sheet)
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data as Dictionary if data is Dictionary else {}


## Loads an animated sheet with its timeline (null when the path does not load).
static func load_sheet(path: String, default_frame_size: int = TSpeciesSheet.DEFAULT_FRAME_SIZE) -> TSpeciesSheet:
	var value: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if value == null:
		return null
	return TSpeciesSheet.from_animated(value, read_meta(path), default_frame_size)
