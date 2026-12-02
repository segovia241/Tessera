class_name TSpeciesArt
extends RefCounted
## The graphics and cry of one species form in a project, as the game reads them, for the species
## graphics editor. Paths follow the game's lookups (`TSpeciesSheets`, `TBw2Followers`, the field
## move cut-in): inside the project
## - front / back: `assets/bw2/pokemon/animated/<id>/front.png` (`_female`, `_shiny`,
##   `_female_shiny`) with the timeline `front.json` that every variant of that side shares;
## - icon: `assets/bw2/pokemon/icons/<id>.png` (same suffixes), two square frames in a row;
## - overworld: `assets/pokemon/overworld/<id>/normal.png` (`shiny`, `female`, `female_shiny`), a
##   character sheet (3 columns: still, step, other step; 4 rows: down, up, left, right) or the old
##   strip of six square frames (down, down, up, up, left, left); and the same for the Pokémon
##   surfing (`surf.png`, `surf_shiny.png`, `surf_female.png`, `surf_female_shiny.png`) and flying
##   (`fly…`), used out on the map in those states (`TBw2OverworldArt`);
## - footprint: `assets/bw2/pokemon/footprints/<id>.png`, a square print (16x16 in B2W2);
## - cry: `assets/pokemon/cries/<id>.ogg` (or `.wav`, `.mp3`);
## - on the map: `data/overworld_profiles.json` ({<id>: {locomotion, behavior, sleeps}}), how the
##   species moves and behaves out on the map (`TBw2WildProfile`; what is not set comes from its data);
## - Pokédex entry: `data/pokedex/entries.json` ({<id>: {category, text (per language), height,
##   weight, color, shape}}), for the Pokédex.
## Where the project has nothing, the art Tessera ships (the same folders a new project gets) is
## shown as the default. `prepare` turns a chosen file into what the game reads; `save` writes it.
@warning_ignore_start("integer_division")

enum Slot { FRONT, BACK, ICON, OVERWORLD, FOOTPRINT, OVERWORLD_SURF, OVERWORLD_FLY }
## What `has` finds for a slot.
enum Has { OWN, INHERITED, MISSING }

## The overworld slots: walking, surfing, flying.
const OVERWORLD_SLOTS: Array[Slot] = [Slot.OVERWORLD, Slot.OVERWORLD_SURF, Slot.OVERWORLD_FLY]
## The file prefix of each overworld slot ("" for walking).
const OVERWORLD_PREFIXES: Dictionary[Slot, String] = {Slot.OVERWORLD: "", Slot.OVERWORLD_SURF: "surf", Slot.OVERWORLD_FLY: "fly"}
## Pokémon Essentials' following sheets (4 by 4 frames: down, left, right, up) become ours.
const ESSENTIALS_ROWS: Array[int] = [0, 3, 1, 2]
const ESSENTIALS_COLUMNS: Array[int] = [0, 1, 3]
## Frames this big that are drawn at twice the size are halved to the DS size.
const DOUBLED_FRAME: int = 64
## The smallest Essentials following sheet (4 frames of 32): a smaller square is one frame.
const ESSENTIALS_MIN: int = 128

const ANIMATED_DIR: String = "assets/bw2/pokemon/animated"
const ICON_DIR: String = "assets/bw2/pokemon/icons"
const OVERWORLD_DIR: String = "assets/pokemon/overworld"
const CRY_DIR: String = "assets/pokemon/cries"
const FOOTPRINT_DIR: String = "assets/bw2/pokemon/footprints"
const DEX_FILE: String = "data/pokedex/entries.json"
const PROFILE_FILE: String = "data/overworld_profiles.json"
const DEFAULT_DEX: String = "res://templates/pokebw2/data/pokedex/entries.json"
const COLORS: PackedStringArray = ["Red", "Blue", "Yellow", "Green", "Black", "Brown", "Purple", "Gray", "White", "Pink"]
const SHAPES: PackedStringArray = ["Head", "Serpentine", "Finned", "HeadArms", "HeadBase", "BipedalTail", "HeadLegs",
	"Quadruped", "Winged", "Multiped", "MultiBody", "Bipedal", "MultiWinged", "Insectoid"]
const DEX_LANGUAGES: PackedStringArray = ["en", "es"]
## Where a project keeps its battle dex's species (its own copy of the module).
const PROJECT_DEX: String = "addons/tessera_pokebw2/battle/showdown/dex_data/species"
const INDEX_CACHE: String = "user://species_index_cache.json"
const DEFAULT_OVERWORLD: String = "res://addons/tessera_pokebw2/art/pokemon/overworld"
const CRY_EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const IMAGE_EXTENSIONS: PackedStringArray = ["png", "gif", "webp", "jpg", "jpeg"]
const AUDIO_EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const TICKS_PER_SECOND: int = 60
const DEFAULT_TICKS: int = 6
const GIF_DEFAULT_DELAY_CS: int = 10
const OVERWORLD_FRAMES: int = 6
const ICON_FRAMES: int = 2

## What a chosen file becomes: the sheet to write and, for front and back, its timeline.
class Prepared:
	extends RefCounted
	var image: Image = null
	var meta: Dictionary = {}
	var frame_count: int = 1
	var error: String = ""
	var source: String = ""

var project_dir: String = ""
var species: String = ""
var base_species: String = ""
var id: String = ""


func _init(p_project_dir: String = "", p_species: String = "") -> void:
	project_dir = p_project_dir
	set_species(p_species)


## `base` is the species a form falls back to ("" for a base species).
func set_species(value: String, base: String = "") -> void:
	species = value
	base_species = base
	id = TSpeciesSheets.sprite_id(value)


## The file a slot uses in the project (absolute), whether it exists or not.
func project_path(slot: Slot, shiny: bool, female: bool) -> String:
	return project_dir.path_join(relative_path(slot, shiny, female))


## The path of a slot inside a game (`res://` + this).
func relative_path(slot: Slot, shiny: bool, female: bool) -> String:
	match slot:
		Slot.FRONT, Slot.BACK:
			var side: String = "front" if slot == Slot.FRONT else "back"
			return ANIMATED_DIR.path_join(id).path_join(side + _suffix(shiny, female) + ".png")
		Slot.ICON:
			return ICON_DIR.path_join(id + _suffix(shiny, female) + ".png")
		Slot.FOOTPRINT:
			return FOOTPRINT_DIR.path_join(id + ".png")
	return OVERWORLD_DIR.path_join(id).path_join(overworld_name(slot, shiny, female))


## The timeline of a front or back side in the project (absolute), shared by its variants.
func meta_project_path(slot: Slot) -> String:
	var side: String = "front" if slot == Slot.FRONT else "back"
	return project_dir.path_join(ANIMATED_DIR).path_join(id).path_join(side + ".json")


func cry_project_path(extension: String = "ogg") -> String:
	return project_dir.path_join(CRY_DIR).path_join(id + "." + extension)


## The cry file the project has (absolute), or "".
func existing_cry() -> String:
	for extension: String in CRY_EXTENSIONS:
		var path: String = cry_project_path(extension)
		if FileAccess.file_exists(path):
			return path
	return ""


## What a slot shows now, found the way the game finds it: the variant, then the ones the game
## falls back to (`fallbacks`), for this form and then its base species, in the project and then in
## Tessera's art. {image, meta, source ("project", "default" or ""), path (relative), exact (bool)}.
## `skip_own` leaves out the project's own file for this exact variant (what shows once it is removed).
func current(slot: Slot, shiny: bool, female: bool, skip_own: bool = false) -> Dictionary:
	var ids: PackedStringArray = [id]
	var base_id: String = TSpeciesSheets.sprite_id(base_species)
	if not base_id.is_empty() and base_id != id:
		ids.append(base_id)
	var own_id: String = id
	for candidate: String in ids:
		id = candidate
		for variant: Vector2i in fallbacks(slot, shiny, female):
			var variant_shiny: bool = variant.x == 1
			var variant_female: bool = variant.y == 1
			var exact: bool = candidate == own_id and variant_shiny == shiny and variant_female == female
			var path: String = project_path(slot, variant_shiny, variant_female)
			if FileAccess.file_exists(path) and not (skip_own and exact):
				var image: Image = Image.load_from_file(path)
				if image != null:
					var found: Dictionary = {"image": image, "meta": _read_json(_meta_for(slot, path)), "source": "project",
						"path": relative_path(slot, variant_shiny, variant_female), "exact": exact}
					id = own_id
					return found
			var fallback: String = default_path(slot, variant_shiny, variant_female)
			if not fallback.is_empty():
				var texture: Texture2D = load(fallback) as Texture2D
				if texture != null:
					var found_default: Dictionary = {"image": texture.get_image(), "meta": _read_json(_meta_for(slot, fallback)),
						"source": "default", "path": relative_path(slot, variant_shiny, variant_female), "exact": exact}
					id = own_id
					return found_default
	id = own_id
	return {"image": null, "meta": {}, "source": "", "path": "", "exact": false}


## Whether a slot has a file of its own (in the project or Tessera's art), only one the game falls
## back to (another variant, or the base species' for a form), or none: `current` by file names only,
## no picture loaded, for the missing sprites report.
func has(slot: Slot, shiny: bool, female: bool) -> Has:
	var ids: PackedStringArray = [id]
	var base_id: String = TSpeciesSheets.sprite_id(base_species)
	if not base_id.is_empty() and base_id != id:
		ids.append(base_id)
	var own_id: String = id
	var found: Has = Has.MISSING
	for candidate: String in ids:
		id = candidate
		for variant: Vector2i in fallbacks(slot, shiny, female):
			var variant_shiny: bool = variant.x == 1
			var variant_female: bool = variant.y == 1
			if FileAccess.file_exists(project_path(slot, variant_shiny, variant_female)) or not default_path(slot, variant_shiny, variant_female).is_empty():
				found = Has.OWN if candidate == own_id and variant_shiny == shiny and variant_female == female else Has.INHERITED
				break
		if found != Has.MISSING:
			break
	id = own_id
	return found


## The variants the game tries for one, in order, as (shiny, female) pairs.
static func fallbacks(slot: Slot, shiny: bool, female: bool) -> Array[Vector2i]:
	if slot == Slot.FOOTPRINT:
		return [Vector2i(0, 0)] as Array[Vector2i]
	return TSpeciesSheets.variant_order(shiny, female)


## The art Tessera ships for a slot, or "" when it has none.
func default_path(slot: Slot, shiny: bool, female: bool) -> String:
	var path: String = ""
	if OVERWORLD_SLOTS.has(slot):
		path = DEFAULT_OVERWORLD.path_join(id).path_join(overworld_name(slot, shiny, female))
	else:
		path = "res://templates/pokebw2".path_join(relative_path(slot, shiny, female))
	return path if ResourceLoader.exists(path) else ""


## Turns a chosen file into the sheet of `slot`. For a sheet image (PNG with several frames),
## `frame_size` gives the cell size (ZERO: square cells as tall as the image, or one frame);
## `ticks` is how long each of its frames shows (GIFs keep their own delays).
static func prepare(slot: Slot, file: String, frame_size: Vector2i = Vector2i.ZERO, ticks: int = DEFAULT_TICKS) -> Prepared:
	var result: Prepared = Prepared.new()
	result.source = file
	var extension: String = file.get_extension().to_lower()
	if not extension in IMAGE_EXTENSIONS:
		result.error = "APP_SPECIES_ART_ERROR_FORMAT"
		return result
	var frames: Array[Image] = []
	var delays: PackedInt32Array = PackedInt32Array()
	if extension == "gif":
		var gif: TGifDecoder = TGifDecoder.new()
		if not gif.decode_file(file):
			result.error = "APP_SPECIES_ART_ERROR_GIF"
			return result
		for frame: TGifDecoder.Frame in gif.frames:
			frames.append(frame.image)
			var cs: int = frame.delay_cs if frame.delay_cs > 1 else GIF_DEFAULT_DELAY_CS
			delays.append(maxi(1, roundi(cs * TICKS_PER_SECOND / 100.0)))
	else:
		var image: Image = Image.load_from_file(file)
		if image == null or image.is_empty():
			result.error = "APP_SPECIES_ART_ERROR_READ"
			return result
		image.convert(Image.FORMAT_RGBA8)
		if OVERWORLD_SLOTS.has(slot):
			var sheet: Image = overworld_sheet(image)
			if sheet != null:
				result.image = sheet
				result.frame_count = 12 if sheet.get_width() * 4 == sheet.get_height() * 3 else OVERWORLD_FRAMES
				return result
		frames = split(image, frame_size, slot)
		for i: int in frames.size():
			delays.append(maxi(1, ticks))
	match slot:
		Slot.ICON:
			return _prepare_strip(result, frames, ICON_FRAMES, "APP_SPECIES_ART_ERROR_ICON")
		Slot.OVERWORLD, Slot.OVERWORLD_SURF, Slot.OVERWORLD_FLY:
			return _prepare_strip(result, frames, OVERWORLD_FRAMES, "APP_SPECIES_ART_ERROR_OVERWORLD")
		Slot.FOOTPRINT:
			return _prepare_strip(result, frames.slice(0, 1), 1, "APP_SPECIES_ART_ERROR_FOOTPRINT")
	return _prepare_animated(result, frames, delays)


## Takes a sheet that comes with its own timeline (`front.json` / `back.json` in the B2W2 format the
## game reads): the image is kept as it is and the timeline is used instead of a new one. Refused
## when the timeline does not fit the image.
static func prepare_with_meta(file: String, meta: Dictionary) -> Prepared:
	var result: Prepared = Prepared.new()
	result.source = file
	var image: Image = Image.load_from_file(file)
	if image == null or image.is_empty():
		result.error = "APP_SPECIES_ART_ERROR_READ"
		return result
	var size: Vector2i = _size_of(meta)
	var columns: int = int(meta.get("columns", 0))
	var count: int = int(meta.get("frame_count", 0))
	var sequences: Array = meta.get("sequences", []) as Array if meta.get("sequences") is Array else []
	if size.x <= 0 or size.y <= 0 or columns <= 0 or count <= 0 or sequences.is_empty() \
			or size.x * columns > image.get_width() or size.y * ceili(float(count) / columns) > image.get_height():
		result.error = "APP_SPECIES_ART_ERROR_TIMELINE"
		return result
	image.convert(Image.FORMAT_RGBA8)
	result.image = image
	result.meta = meta
	result.frame_count = count
	return result


## Cuts a sheet into frames. ZERO size: an image wider than tall whose width is a multiple of its
## height is a row of square frames; anything else is one frame. Empty cells at the end are dropped.
static func split(image: Image, frame_size: Vector2i, slot: Slot = Slot.FRONT) -> Array[Image]:
	var size: Vector2i = frame_size
	var w: int = image.get_width()
	var h: int = image.get_height()
	if size.x <= 0 or size.y <= 0:
		if w > h and h > 0 and w % h == 0:
			size = Vector2i(h, h)
		else:
			size = Vector2i(w, h)
	size = Vector2i(mini(size.x, w), mini(size.y, h))
	var columns: int = maxi(1, w / size.x)
	var rows: int = maxi(1, h / size.y)
	var out: Array[Image] = []
	for row: int in rows:
		for column: int in columns:
			out.append(image.get_region(Rect2i(column * size.x, row * size.y, size.x, size.y)))
	if slot == Slot.FOOTPRINT:
		return [image] as Array[Image]
	if slot == Slot.FRONT or slot == Slot.BACK:
		while out.size() > 1 and out[out.size() - 1].is_invisible():
			out.remove_at(out.size() - 1)
	return out


static func _prepare_animated(result: Prepared, frames: Array[Image], delays: PackedInt32Array) -> Prepared:
	if frames.is_empty():
		result.error = "APP_SPECIES_ART_ERROR_READ"
		return result
	var size: Vector2i = frames[0].get_size()
	var count: int = frames.size()
	var columns: int = count if count <= 12 else ceili(sqrt(float(count)))
	var rows: int = ceili(float(count) / columns)
	var sheet: Image = Image.create_empty(size.x * columns, size.y * rows, false, Image.FORMAT_RGBA8)
	var timeline: Array = []
	for i: int in count:
		var frame: Image = frames[i]
		if frame.get_size() != size:
			frame = frame.duplicate() as Image
			frame.crop(size.x, size.y)
		sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, size), Vector2i((i % columns) * size.x, (i / columns) * size.y))
		timeline.append([i, delays[i] if i < delays.size() else DEFAULT_TICKS])
	result.image = sheet
	result.frame_count = count
	result.meta = {"fps": TICKS_PER_SECOND, "frame_size": [size.x, size.y], "columns": columns,
		"frame_count": count, "sequences": [{"loop": true, "loop_start": 0, "frames": timeline}]}
	return result


static func _prepare_strip(result: Prepared, frames: Array[Image], wanted: int, error_key: String) -> Prepared:
	if frames.size() == 1 and wanted == ICON_FRAMES and frames[0].get_width() == frames[0].get_height():
		frames.append(frames[0])
	if frames.size() < wanted:
		result.error = error_key
		return result
	var size: Vector2i = frames[0].get_size()
	if size.x != size.y:
		result.error = error_key
		return result
	var strip: Image = Image.create_empty(size.x * wanted, size.y, false, Image.FORMAT_RGBA8)
	for i: int in wanted:
		strip.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i(i * size.x, 0))
	result.image = strip
	result.frame_count = wanted
	return result


## Whether saving `prepared` as this variant would change the timeline the other variants of the
## side use: they share one JSON, so their frames must keep the same size, columns and count.
func timeline_conflict(slot: Slot, shiny: bool, female: bool, prepared: Prepared) -> bool:
	if slot != Slot.FRONT and slot != Slot.BACK:
		return false
	var current_meta: Dictionary = _read_json(meta_project_path(slot))
	if current_meta.is_empty():
		return false
	for variant: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var other_shiny: bool = variant.x == 1
		var other_female: bool = variant.y == 1
		if other_shiny == shiny and other_female == female:
			continue
		if FileAccess.file_exists(project_path(slot, other_shiny, other_female)):
			return not _same_layout(current_meta, prepared.meta)
	return false


## Writes a prepared sheet (and its timeline) as this variant. Returns an error key or "".
func save(slot: Slot, shiny: bool, female: bool, prepared: Prepared) -> String:
	if prepared == null or prepared.image == null:
		return "APP_SPECIES_ART_ERROR_READ"
	var path: String = project_path(slot, shiny, female)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if prepared.image.save_png(path) != OK:
		return "APP_SPECIES_ART_ERROR_WRITE"
	if not prepared.meta.is_empty():
		var file: FileAccess = FileAccess.open(meta_project_path(slot), FileAccess.WRITE)
		if file == null:
			return "APP_SPECIES_ART_ERROR_WRITE"
		file.store_string(JSON.stringify(prepared.meta))
		file.close()
	return ""


## How far off the ground a side stands (the timeline's `"float"`, in sheet pixels; negative sinks
## it), as the game reads it now.
func height_of(slot: Slot) -> int:
	return int((current(slot, false, false).get("meta", {}) as Dictionary).get("float", 0))


## Writes a side's height into its timeline in the project. A side the project does not have yet
## is first copied from the art Tessera ships, since the timeline goes beside its sheet. Returns an
## error key or "".
func save_height(slot: Slot, height: int) -> String:
	var meta_path: String = meta_project_path(slot)
	var meta: Dictionary = _read_json(meta_path)
	if not FileAccess.file_exists(project_path(slot, false, false)):
		var shown: Dictionary = current(slot, false, false)
		var image: Image = shown.get("image") as Image
		if image == null or image.is_empty():
			return "APP_SPECIES_ART_ERROR_READ"
		meta = (shown.get("meta", {}) as Dictionary).duplicate(true)
		for variant: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			var source: String = default_path(slot, variant.x == 1, variant.y == 1)
			var copy: Texture2D = load(source) as Texture2D if not source.is_empty() else null
			var target: String = project_path(slot, variant.x == 1, variant.y == 1)
			if copy == null or FileAccess.file_exists(target):
				continue
			DirAccess.make_dir_recursive_absolute(target.get_base_dir())
			if copy.get_image().save_png(target) != OK:
				return "APP_SPECIES_ART_ERROR_WRITE"
		if not FileAccess.file_exists(project_path(slot, false, false)):
			DirAccess.make_dir_recursive_absolute(meta_path.get_base_dir())
			if image.save_png(project_path(slot, false, false)) != OK:
				return "APP_SPECIES_ART_ERROR_WRITE"
	if height == 0:
		meta.erase("float")
	else:
		meta["float"] = height
	if meta.is_empty():
		if FileAccess.file_exists(meta_path):
			DirAccess.remove_absolute(meta_path)
		return ""
	var file: FileAccess = FileAccess.open(meta_path, FileAccess.WRITE)
	if file == null:
		return "APP_SPECIES_ART_ERROR_WRITE"
	file.store_string(JSON.stringify(meta))
	file.close()
	return ""


## Removes this variant from the project (the game then uses its default or the next variant);
## the timeline goes with the last variant of its side.
func remove(slot: Slot, shiny: bool, female: bool) -> void:
	var path: String = project_path(slot, shiny, female)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
		if FileAccess.file_exists(path + ".import"):
			DirAccess.remove_absolute(path + ".import")
	if slot != Slot.FRONT and slot != Slot.BACK:
		return
	for variant: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		if FileAccess.file_exists(project_path(slot, variant.x == 1, variant.y == 1)):
			return
	if FileAccess.file_exists(meta_project_path(slot)):
		DirAccess.remove_absolute(meta_project_path(slot))


## Copies a cry into the project, replacing one with another extension. Returns an error key or "".
func save_cry(file: String) -> String:
	var extension: String = file.get_extension().to_lower()
	if not extension in AUDIO_EXTENSIONS:
		return "APP_SPECIES_ART_ERROR_FORMAT"
	if load_audio(file) == null:
		return "APP_SPECIES_ART_ERROR_AUDIO"
	remove_cry()
	var target: String = cry_project_path(extension)
	DirAccess.make_dir_recursive_absolute(target.get_base_dir())
	if DirAccess.copy_absolute(file, target) != OK:
		return "APP_SPECIES_ART_ERROR_WRITE"
	return ""


func remove_cry() -> void:
	for extension: String in CRY_EXTENSIONS:
		var path: String = cry_project_path(extension)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
			if FileAccess.file_exists(path + ".import"):
				DirAccess.remove_absolute(path + ".import")


## The Pokédex entry of this form: the project's, else Tessera's, for the form and then its base
## species; {} when there is none. `source` says where it came from ("project", "default", "").
func dex_entry() -> Dictionary:
	for candidate: String in _dex_ids():
		var project: Dictionary = _read_json(project_dir.path_join(DEX_FILE))
		if project.get(candidate) is Dictionary:
			var found: Dictionary = (project[candidate] as Dictionary).duplicate(true)
			found["source"] = "project" if candidate == id else "inherited"
			return found
		var shipped: Dictionary = _default_dex()
		if shipped.get(candidate) is Dictionary:
			var found_default: Dictionary = (shipped[candidate] as Dictionary).duplicate(true)
			found_default["source"] = "default" if candidate == id else "inherited"
			return found_default
	return {}


## This form's profile on the map as the project sets it ({locomotion, behavior, sleeps}, each
## only when set).
func profile() -> Dictionary:
	var all: Dictionary = _read_json(project_dir.path_join(PROFILE_FILE))
	return (all[id] as Dictionary).duplicate() if all.get(id) is Dictionary else {}


## Writes this form's profile (an empty one removes it). Returns an error key or "".
func save_profile(value: Dictionary) -> String:
	var path: String = project_dir.path_join(PROFILE_FILE)
	var all: Dictionary = _read_json(path)
	if value.is_empty():
		all.erase(id)
	else:
		all[id] = value
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "APP_SPECIES_ART_ERROR_WRITE"
	file.store_string(JSON.stringify(all, "\t"))
	file.close()
	return ""


## Writes this form's Pokédex entry into the project's `entries.json` (made from Tessera's when the
## project has none). Returns an error key or "".
func save_dex_entry(value: Dictionary) -> String:
	var path: String = project_dir.path_join(DEX_FILE)
	var all: Dictionary = _read_json(path)
	if all.is_empty():
		all = _default_dex().duplicate(true)
	var clean: Dictionary = value.duplicate(true)
	clean.erase("source")
	all[id] = clean
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "APP_SPECIES_ART_ERROR_WRITE"
	file.store_string(JSON.stringify(all))
	file.close()
	return ""


func _dex_ids() -> PackedStringArray:
	var ids: PackedStringArray = [id]
	var base_id: String = TSpeciesSheets.sprite_id(base_species)
	if not base_id.is_empty() and base_id != id:
		ids.append(base_id)
	return ids


static var _shipped_dex: Dictionary = {}


static func _default_dex() -> Dictionary:
	if _shipped_dex.is_empty():
		_shipped_dex = _read_json(DEFAULT_DEX)
	return _shipped_dex


## Loads an audio file from disk to play it, or null.
## The cry Tessera ships for this species (`res://`), "" when it has none (`TBw2Cries`).
func default_cry() -> String:
	for candidate: String in [species, base_species]:
		if candidate.is_empty():
			continue
		for extension: String in CRY_EXTENSIONS:
			var path: String = TBw2Cries.DIRS[1].path_join(TSpeciesSheets.sprite_id(candidate) + "." + extension)
			if FileAccess.file_exists(path):
				return path
	return ""


static func load_audio(file: String) -> AudioStream:
	if not FileAccess.file_exists(file):
		return null
	match file.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(file)
		"wav":
			return AudioStreamWAV.load_from_file(file)
		"mp3":
			return AudioStreamMP3.load_from_file(file)
	return null


## The species of a project with their forms, read from its battle dex
## (`addons/tessera_pokebw2/battle/showdown/dex_data/species/*.tres` in the project, else
## Tessera's): [{name, num, forms: [{name, forme, gender}]}], by National Dex number. Species a game
## adds to its dex show up here, in the editor's list and in the bulk import folders. Only the
## `[resource]` fields each needs are read (half a second for 1500 files), and the result is kept in
## memory and in `INDEX_CACHE` until species are added or removed (the folder's file count and
## modification time). The project's own species (`TSpeciesFiles.new_species`, made in the Creatures
## module) go among them by number, and its own forms of Tessera's species (Kyurem-Mega, made on the
## Mega page) among that species' forms (`TSpeciesFiles.own_forms_of_others`).
static func species_index(p_project_dir: String = "") -> Array:
	var tessera: Array = _tessera_index(p_project_dir)
	if p_project_dir.is_empty():
		return tessera
	var extra_forms: Array[Dictionary] = TSpeciesFiles.own_forms_of_others(p_project_dir)
	if not extra_forms.is_empty():
		tessera = tessera.duplicate()
		for i: int in tessera.size():
			var entry: Dictionary = tessera[i] as Dictionary
			for extra: Dictionary in extra_forms:
				if extra["base"] == entry["name"]:
					if tessera[i] == entry:
						entry = entry.duplicate(true)
						tessera[i] = entry
					(entry["forms"] as Array).append(extra["form"])
	var own: Array = TSpeciesFiles.new_species(p_project_dir)
	if own.is_empty():
		return tessera
	var merged: Array = tessera + own
	merged.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["num"]) < int(b["num"]))
	return merged


## Tessera's species (or a project's own copy of the Dex): the index `species_index` lists first.
static func _tessera_index(p_project_dir: String) -> Array:
	var dir: String = ""
	if not p_project_dir.is_empty():
		dir = p_project_dir.path_join(PROJECT_DEX)
	if dir.is_empty() or not DirAccess.dir_exists_absolute(dir):
		dir = ProjectSettings.globalize_path(BattleDex.DEX_DIR.path_join("species"))
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	var stamp: String = "%d:%d:%d" % [INDEX_VERSION, files.size(), FileAccess.get_modified_time(dir)]
	var cached: Dictionary = _index_cache.get(dir, {})
	if cached.get("stamp") == stamp:
		return cached["index"] as Array
	var on_disk: Dictionary = _read_json(INDEX_CACHE)
	var saved: Dictionary = on_disk.get(dir, {}) as Dictionary if on_disk.get(dir) is Dictionary else {}
	if saved.get("stamp") == stamp and saved.get("index") is Array:
		_index_cache[dir] = saved
		return saved["index"] as Array
	var by_name: Dictionary[String, Dictionary] = {}
	for file: String in files:
		if file.get_extension() != "tres":
			continue
		var fields: Dictionary = _species_fields(dir.path_join(file))
		if not str(fields.get("name", "")).is_empty() and (int(fields.get("num", 0)) > 0 or not str(fields.get("base_species", "")).is_empty()):
			by_name[str(fields["name"])] = fields
	var bases: Array[Dictionary] = []
	for species_name: String in by_name:
		var fields: Dictionary = by_name[species_name]
		if str(fields.get("base_species", "")).is_empty() or fields.get("base_species") == species_name:
			bases.append(fields)
	bases.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["num"]) < int(b["num"]) if int(a["num"]) != int(b["num"]) else str(a["name"]) < str(b["name"]))
	var claimed: Dictionary[String, bool] = {}
	var index: Array = []
	for base: Dictionary in bases:
		var forms: Array = [_form_of(base)]
		claimed[str(base["name"])] = true
		var names: PackedStringArray = base.get("other_formes", PackedStringArray()) as PackedStringArray
		if not str(base.get("can_gigantamax", "")).is_empty():
			names.append(str(base["name"]) + "-Gmax")
		for form_name: String in names:
			if by_name.has(form_name) and not claimed.has(form_name):
				forms.append(_form_of(by_name[form_name]))
				claimed[form_name] = true
		for form_name: String in by_name:
			if not claimed.has(form_name) and by_name[form_name].get("base_species") == base["name"]:
				forms.append(_form_of(by_name[form_name]))
				claimed[form_name] = true
		index.append({"name": base["name"], "num": base["num"], "forms": forms})
	_index_cache[dir] = {"stamp": stamp, "index": index}
	on_disk[dir] = _index_cache[dir]
	var out: FileAccess = FileAccess.open(INDEX_CACHE, FileAccess.WRITE)
	if out != null:
		out.store_string(JSON.stringify(on_disk))
		out.close()
	return index


static var _index_cache: Dictionary = {}
## Changes when what the index holds changes, so an index kept on disk is made again (2: forms with
## no number of their own, Deerling's seasons, are listed).
const INDEX_VERSION: int = 2


## The first frame of a species' menu icon as the game would show it (project, then Tessera), at
## most `side` pixels, or null when it has none.
static func menu_icon(p_project_dir: String, species_name: String, side: int) -> Texture2D:
	var finder: TSpeciesArt = TSpeciesArt.new(p_project_dir, species_name)
	var image: Image = finder.current(Slot.ICON, false, false).get("image") as Image
	if image == null or image.is_empty():
		return null
	var height: int = image.get_height()
	var frame: Image = image.get_region(Rect2i(0, 0, mini(height, image.get_width()), height))
	if height > side:
		frame.resize(side, side, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(frame)


static func _form_of(fields: Dictionary) -> Dictionary:
	return {"name": fields.get("name", ""), "forme": fields.get("forme", ""), "gender": fields.get("gender", "")}


## The few fields the index needs from a species `.tres`, from its `[resource]` section.
static func _species_fields(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var at: int = text.rfind("[resource]")
	if at < 0:
		return {}
	if _field_pattern == null:
		_field_pattern = RegEx.create_from_string("(?m)^(name|num|base_species|forme|gender|can_gigantamax|other_formes) = (.*)$")
	var out: Dictionary = {}
	for found: RegExMatch in _field_pattern.search_all(text, at):
		var key: String = found.get_string(1)
		var value: String = found.get_string(2).strip_edges()
		if key == "num":
			out[key] = value.to_int()
		elif key == "other_formes":
			var names: PackedStringArray = PackedStringArray()
			for part: String in value.trim_prefix("PackedStringArray(").trim_suffix(")").split(",", false):
				names.append(part.strip_edges().trim_prefix("\"").trim_suffix("\""))
			out[key] = names
		else:
			out[key] = value.trim_prefix("\"").trim_suffix("\"")
	return out


static var _field_pattern: RegEx = null


static func _same_layout(a: Dictionary, b: Dictionary) -> bool:
	return _size_of(a) == _size_of(b) and int(a.get("columns", 0)) == int(b.get("columns", 0)) \
		and int(a.get("frame_count", 0)) == int(b.get("frame_count", 0))


static func _size_of(meta: Dictionary) -> Vector2i:
	var value: Array = meta.get("frame_size", []) as Array
	return Vector2i(int(value[0]), int(value[1])) if value.size() == 2 else Vector2i.ZERO


static func _meta_for(slot: Slot, sheet: String) -> String:
	if slot != Slot.FRONT and slot != Slot.BACK:
		return ""
	return TSpeciesSheets.meta_path(sheet)


static func _read_json(path: String) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data as Dictionary if data is Dictionary else {}


static func _suffix(shiny: bool, female: bool) -> String:
	return ("_female" if female else "") + ("_shiny" if shiny else "")


## The file of an overworld slot's variant: `normal.png`… for walking, `surf_female_shiny.png`… for
## the others (`TBw2OverworldArt.file_name`).
static func overworld_name(slot: Slot, shiny: bool, female: bool) -> String:
	var prefix: String = OVERWORLD_PREFIXES.get(slot, "")
	if prefix.is_empty():
		if female:
			return "female_shiny.png" if shiny else "female.png"
		return "shiny.png" if shiny else "normal.png"
	return prefix + ("_female" if female else "") + ("_shiny" if shiny else "") + ".png"


## An overworld image as the game reads it, or null when it is not one of these: a character sheet
## (3 by 4 square frames) or a strip of six, kept; Pokémon Essentials' following sheet (4 by 4),
## turned into a character sheet. Frames of 64 or more drawn at twice the size are halved.
static func overworld_sheet(image: Image) -> Image:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var out: Image = null
	if w * 4 == h * 3 and w % 3 == 0:
		out = image.duplicate() as Image
	elif w == h * OVERWORLD_FRAMES:
		return image.duplicate() as Image
	elif w == h and w % 4 == 0 and w >= ESSENTIALS_MIN:
		var side: int = w / 4
		out = Image.create_empty(side * 3, side * 4, false, Image.FORMAT_RGBA8)
		for row: int in 4:
			for column: int in 3:
				out.blit_rect(image, Rect2i(ESSENTIALS_COLUMNS[column] * side, ESSENTIALS_ROWS[row] * side, side, side), Vector2i(column * side, row * side))
	if out == null:
		return null
	if out.get_width() / 3 >= DOUBLED_FRAME and _is_doubled(out):
		out.resize(out.get_width() / 2, out.get_height() / 2, Image.INTERPOLATE_NEAREST)
	return out


## Whether every 2 by 2 block of `image` is one color (drawn at twice the size).
static func _is_doubled(image: Image) -> bool:
	if image.get_width() % 2 != 0 or image.get_height() % 2 != 0:
		return false
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			var color: Color = image.get_pixel(x, y)
			if image.get_pixel(x + 1, y) != color or image.get_pixel(x, y + 1) != color or image.get_pixel(x + 1, y + 1) != color:
				return false
	return true
