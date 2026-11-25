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


## The sheet of a species in `dir`, or "" when there is none. Tries female (shiny or not), then
## shiny, then the normal sheet, for its id and then for the base species.
static func sheet_path(dir: String, species: String, back: bool, shiny: bool = false, female: bool = false) -> String:
	if dir.is_empty() or species.is_empty():
		return ""
	var side: String = "back" if back else "front"
	var shiny_suffix: String = "_shiny" if shiny else ""
	for id: String in candidate_ids(species):
		if id.is_empty():
			continue
		var names: PackedStringArray = PackedStringArray()
		if female:
			names.append(side + "_female" + shiny_suffix + ".png")
		names.append(side + shiny_suffix + ".png")
		if shiny:
			names.append(side + ".png")
		for file: String in names:
			var path: String = dir.path_join(id).path_join(file)
			if ResourceLoader.exists(path):
				return path
	return ""


## The menu icon of a species in `dir`, or "": `<id>_female_shiny`, `_female`, `_shiny`, plain.
static func icon_path(dir: String, species: String, shiny: bool = false, female: bool = false) -> String:
	if dir.is_empty() or species.is_empty():
		return ""
	var suffixes: PackedStringArray = PackedStringArray()
	if female:
		suffixes.append("_female_shiny" if shiny else "_female")
	if shiny:
		suffixes.append("_shiny")
	suffixes.append("")
	for id: String in candidate_ids(species):
		if id.is_empty():
			continue
		for suffix: String in suffixes:
			var path: String = dir.path_join(id + suffix + ".png")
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
