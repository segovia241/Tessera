class_name TSpeciesBulk
extends RefCounted
## Bulk import of species graphics. `make_template` writes a folder with one folder per form
## (`0006 Charizard`, `0006 Charizard-Mega-X`), a README with the file names, and `_example`
## filled with real files. The user drops files into the forms' folders; `scan` reads them back by
## name and `apply` converts and saves each one into the project like the editor does
## (`TSpeciesArt`). Folders whose name starts with `_` are skipped.
##
## A file name is `<kind>[_female][_shiny][@<w>x<h>[@<ticks>]].<extension>`:
## kinds `front`, `back` (PNG, GIF, WEBP), `icon`, `overworld`, `surf`, `fly` (the overworld sheets
## walking, surfing and flying), `footprint` (PNG, GIF) and `cry`
## (OGG, WAV, MP3, no variants). `@<w>x<h>` gives the frame size of a front or back sprite sheet and
## `@<ticks>` how long each frame shows (60 per second). The import writes the timeline JSON the
## game reads; a `front.json` / `back.json` already in the folder (B2W2 format) is used as it is for
## the PNG sheets of that side instead.

const EXAMPLE_DIR: String = "res://app/modules/pokebw2/species_graphics/example"
const EXAMPLE_NAME: String = "_example"
const README: String = "README.txt"
const KINDS: Dictionary[String, int] = {"front": TSpeciesArt.Slot.FRONT, "back": TSpeciesArt.Slot.BACK,
	"icon": TSpeciesArt.Slot.ICON, "overworld": TSpeciesArt.Slot.OVERWORLD, "footprint": TSpeciesArt.Slot.FOOTPRINT,
	"surf": TSpeciesArt.Slot.OVERWORLD_SURF, "fly": TSpeciesArt.Slot.OVERWORLD_FLY}
const CRY: String = "cry"

## One file found in a filled folder.
class Item:
	extends RefCounted
	var file: String = ""
	var species: String = ""
	var base: String = ""
	var cry: bool = false
	var slot: TSpeciesArt.Slot = TSpeciesArt.Slot.FRONT
	var shiny: bool = false
	var female: bool = false
	var frame_size: Vector2i = Vector2i.ZERO
	var ticks: int = TSpeciesArt.DEFAULT_TICKS
	var error: String = ""

## What `apply` did: how many files it saved and the files it skipped, with the reason (a key).
class Report:
	extends RefCounted
	var imported: int = 0
	var species: int = 0
	var skipped: Array[Dictionary] = []


## The folder name of a form: its National Dex number and its name.
static func folder_name(number: int, form_name: String) -> String:
	return "%04d %s" % [number, form_name.replace("/", "-").replace(":", "")]


## Writes the empty folders (one per form of the project's species, `TSpeciesArt.species_index`), the
## README and the example into `parent/<name>`. Returns the folder made, or "" when it could not be
## written.
static func make_template(parent: String, project_dir: String = "", name: String = "Tessera species") -> String:
	var root: String = parent.path_join(name)
	if DirAccess.make_dir_recursive_absolute(root) != OK:
		return ""
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		var item: Dictionary = entry as Dictionary
		for form: Variant in item.get("forms", []):
			DirAccess.make_dir_recursive_absolute(root.path_join(folder_name(int(item.get("num", 0)), str((form as Dictionary).get("name", "")))))
	var readme: FileAccess = FileAccess.open(root.path_join(README), FileAccess.WRITE)
	if readme != null:
		readme.store_string(readme_text())
		readme.close()
	copy_example(root.path_join(EXAMPLE_NAME))
	return root


## Copies the example folder (real files for Pikachu and Charizard-Mega-X) to `target`.
static func copy_example(target: String) -> int:
	var copied: int = 0
	var source: String = ProjectSettings.globalize_path(EXAMPLE_DIR)
	for folder: String in DirAccess.get_directories_at(source):
		DirAccess.make_dir_recursive_absolute(target.path_join(folder))
		for file: String in DirAccess.get_files_at(source.path_join(folder)):
			if DirAccess.copy_absolute(source.path_join(folder).path_join(file), target.path_join(folder).path_join(file)) == OK:
				copied += 1
	return copied


## The README of a template, in English and Spanish.
static func readme_text() -> String:
	var lines: PackedStringArray = [
		"TESSERA - SPECIES GRAPHICS (bulk import)",
		"",
		"Put files in the folder of each form, then use Import folder in Tessera's species graphics",
		"editor. Empty folders are ignored. Folders starting with _ are ignored (_example shows every kind).",
		"",
		"File names: <kind>[_female][_shiny][@<width>x<height>[@<ticks>]].<extension>",
		"",
		"  front.gif / front.png        front sprite (GIF, sprite sheet or one still image)",
		"  back.gif / back.png          back sprite",
		"  front@80x80.png              a sprite sheet with 80x80 frames",
		"  front@80x80@4.png            ... each frame shown 4 ticks (60 per second; default 6)",
		"  front_shiny.gif              shiny        front_female.gif   female",
		"  front_female_shiny.gif       female shiny",
		"  icon.png                     menu icon: two square frames in a row, or one square frame",
		"  overworld.png                overworld sprite walking: a character sheet (3 columns: still,",
		"                               step, other step; 4 rows: down, up, left, right), Pokémon",
		"                               Essentials' following sheet (4x4) or six frames in a row",
		"                               (down, down, up, up, left, left)",
		"  surf.png                     the same, the Pokémon surfing (out on the map, on water)",
		"  fly.png                      the same, the Pokémon flying (out on the map, in the air)",
		"  footprint.png                one square print (16x16 in Black 2 / White 2)",
		"  cry.ogg / cry.wav / cry.mp3  the cry",
		"",
		"icon, overworld, surf, fly and footprint take _shiny and _female too (footprint has no variants).",
		"Front and back variants share one timeline: their frames must have the same size and count.",
		"Tessera writes the timeline (JSON) itself. If you already have one in the game's format,",
		"put it as front.json / back.json next to the PNG sheets and it is used as it is.",
		"",
		"----------------------------------------------------------------------------------------------",
		"",
		"TESSERA - GRÁFICOS DE ESPECIE (importación masiva)",
		"",
		"Pon los archivos en la carpeta de cada forma y usa Importar carpeta en el editor de gráficos de",
		"especie de Tessera. Las carpetas vacías se ignoran, y también las que empiezan por _ (_example",
		"tiene un ejemplo de cada tipo).",
		"",
		"Nombres: <tipo>[_female][_shiny][@<ancho>x<alto>[@<ticks>]].<extensión>",
		"",
		"  front.gif / front.png        sprite frontal (GIF, hoja de sprites o una imagen quieta)",
		"  back.gif / back.png          sprite trasero",
		"  front@80x80.png              hoja de sprites con fotogramas de 80x80",
		"  front@80x80@4.png            ... cada fotograma dura 4 ticks (60 por segundo; por defecto 6)",
		"  front_shiny.gif              variocolor   front_female.gif   hembra",
		"  front_female_shiny.gif       hembra variocolor",
		"  icon.png                     icono: dos fotogramas cuadrados en fila, o uno solo cuadrado",
		"  overworld.png                sprite de mapa andando: hoja de personaje (3 columnas: quieto,",
		"                               paso, otro paso; 4 filas: abajo, arriba, izquierda, derecha),",
		"                               la hoja de seguidores de Pokémon Essentials (4x4) o seis",
		"                               fotogramas en fila (abajo, abajo, arriba, arriba, izq., izq.)",
		"  surf.png                     igual, el Pokémon surfeando (en el mapa, sobre el agua)",
		"  fly.png                      igual, el Pokémon volando (en el mapa, en el aire)",
		"  footprint.png                una huella cuadrada (16x16 en Negro 2 / Blanco 2)",
		"  cry.ogg / cry.wav / cry.mp3  el grito",
		"",
		"icon, overworld, surf, fly y footprint también aceptan _shiny y _female (footprint no tiene",
		"variantes).",
		"Las variantes de front y back comparten línea de tiempo: sus fotogramas deben tener el mismo",
		"tamaño y número.",
		"Tessera genera la línea de tiempo (JSON) por su cuenta. Si ya tienes una en el formato del",
		"juego, ponla como front.json / back.json junto a las hojas PNG y se usa tal cual.",
	]
	return "\n".join(lines) + "\n"


## Reads a filled folder: every file in the forms' folders, recognised by name.
static func scan(root: String, project_dir: String = "") -> Array[Item]:
	var forms: Dictionary[String, Dictionary] = _forms_by_key(project_dir)
	var out: Array[Item] = []
	for folder: String in DirAccess.get_directories_at(root):
		if folder.begins_with("_"):
			continue
		var form: Dictionary = forms.get(_folder_key(folder), {})
		for file: String in DirAccess.get_files_at(root.path_join(folder)):
			if file.begins_with(".") or file.get_extension().to_lower() in ["import", "txt", "md", "json"]:
				continue
			var item: Item = parse(file)
			item.file = root.path_join(folder).path_join(file)
			if form.is_empty():
				item.error = "APP_SPECIES_ART_BULK_UNKNOWN_FORM"
			else:
				item.species = str(form["name"])
				item.base = str(form["base"])
			out.append(item)
	return out


## Reads a file name (`front_female_shiny@80x80@4.gif`) into what it is for.
static func parse(file: String) -> Item:
	var item: Item = Item.new()
	var extension: String = file.get_extension().to_lower()
	var parts: PackedStringArray = file.get_basename().to_lower().split("@")
	var words: PackedStringArray = parts[0].split("_")
	var kind: String = words[0]
	for i: int in range(1, words.size()):
		match words[i]:
			"shiny":
				item.shiny = true
			"female":
				item.female = true
			_:
				item.error = "APP_SPECIES_ART_BULK_UNKNOWN_NAME"
	if parts.size() > 1:
		var size: PackedStringArray = parts[1].split("x")
		if size.size() == 2 and size[0].is_valid_int() and size[1].is_valid_int():
			item.frame_size = Vector2i(size[0].to_int(), size[1].to_int())
		else:
			item.error = "APP_SPECIES_ART_BULK_UNKNOWN_NAME"
	if parts.size() > 2:
		if parts[2].is_valid_int() and parts[2].to_int() > 0:
			item.ticks = parts[2].to_int()
		else:
			item.error = "APP_SPECIES_ART_BULK_UNKNOWN_NAME"
	if kind == CRY:
		item.cry = true
		if not extension in TSpeciesArt.AUDIO_EXTENSIONS or item.shiny or item.female:
			item.error = "APP_SPECIES_ART_BULK_UNKNOWN_NAME"
	elif KINDS.has(kind):
		item.slot = KINDS[kind] as TSpeciesArt.Slot
		if not extension in TSpeciesArt.IMAGE_EXTENSIONS:
			item.error = "APP_SPECIES_ART_ERROR_FORMAT"
	else:
		item.error = "APP_SPECIES_ART_BULK_UNKNOWN_NAME"
	return item


## Converts and saves every recognised file into the project, the forms in parallel on the
## worker threads (one form's files in order, normal variants first, so the timeline its variants
## share comes from the normal one). Blocks until done; `Job` does the same in the background.
static func apply(project_dir: String, items: Array[Item]) -> Report:
	var job: Job = Job.new(project_dir, items)
	job.run_all()
	return job.report


## A bulk import running on the worker threads: `start()`, then poll `done()` and `progress()`.
class Job:
	extends RefCounted
	var report: Report = Report.new()
	var project_dir: String = ""
	var groups: Array = []
	var total: int = 0
	var _finished: int = 0
	var _task: int = -1
	var _mutex: Mutex = Mutex.new()
	var _touched: Dictionary = {}

	func _init(p_project_dir: String, items: Array[Item]) -> void:
		project_dir = p_project_dir
		var by_species: Dictionary = {}
		for item: Item in items:
			if not item.error.is_empty():
				report.skipped.append({"file": item.file, "reason": item.error})
				continue
			if not by_species.has(item.species):
				by_species[item.species] = []
			(by_species[item.species] as Array).append(item)
			total += 1
		for species: Variant in by_species:
			var group: Array = by_species[species] as Array
			group.sort_custom(func(a: Item, b: Item) -> bool: return TSpeciesBulk._rank(a) < TSpeciesBulk._rank(b))
			groups.append(group)

	func start() -> void:
		if groups.is_empty():
			return
		_task = WorkerThreadPool.add_group_task(_run_group, groups.size(), -1, true, "species bulk import")

	func run_all() -> void:
		for i: int in groups.size():
			_run_group(i)
		_close()

	func done() -> bool:
		if _task < 0:
			return true
		if not WorkerThreadPool.is_group_task_completed(_task):
			return false
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
		_close()
		return true

	## Files handled so far, out of `total`.
	func progress() -> int:
		_mutex.lock()
		var value: int = _finished
		_mutex.unlock()
		return value

	func _close() -> void:
		report.species = _touched.size()

	func _run_group(index: int) -> void:
		var art: TSpeciesArt = TSpeciesArt.new(project_dir)
		for item: Item in groups[index] as Array:
			art.set_species(item.species, item.base if item.base != item.species else "")
			var error: String = ""
			if item.cry:
				error = art.save_cry(item.file)
			else:
				var prepared: TSpeciesArt.Prepared = TSpeciesBulk._prepare(item)
				error = prepared.error
				if error.is_empty() and art.timeline_conflict(item.slot, item.shiny, item.female, prepared):
					error = "APP_SPECIES_ART_ERROR_LAYOUT"
				if error.is_empty():
					error = art.save(item.slot, item.shiny, item.female, prepared)
			_mutex.lock()
			_finished += 1
			if error.is_empty():
				report.imported += 1
				_touched[item.species] = true
			else:
				report.skipped.append({"file": item.file, "reason": error})
			_mutex.unlock()


## A front or back PNG next to a `front.json` / `back.json` uses that timeline; anything else is
## converted (GIF delays, the name's frame size and ticks).
static func _prepare(item: Item) -> TSpeciesArt.Prepared:
	var is_sheet: bool = (item.slot == TSpeciesArt.Slot.FRONT or item.slot == TSpeciesArt.Slot.BACK) and item.file.get_extension().to_lower() != "gif"
	if is_sheet:
		var side: String = "front" if item.slot == TSpeciesArt.Slot.FRONT else "back"
		var meta_file: String = item.file.get_base_dir().path_join(side + ".json")
		if FileAccess.file_exists(meta_file):
			var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_file))
			if meta is Dictionary:
				return TSpeciesArt.prepare_with_meta(item.file, meta as Dictionary)
	return TSpeciesArt.prepare(item.slot, item.file, item.frame_size, item.ticks)


static func _rank(item: Item) -> int:
	return int(item.shiny) + int(item.female) * 2


## Forms by the key of their folder name: lower case, no number, letters and digits only.
static func _forms_by_key(project_dir: String) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	for entry: Variant in TSpeciesArt.species_index(project_dir):
		var item: Dictionary = entry as Dictionary
		for form: Variant in item.get("forms", []):
			var form_name: String = str((form as Dictionary).get("name", ""))
			out[TSpeciesSheets.sprite_id(form_name)] = {"name": form_name, "base": str(item.get("name", ""))}
	return out


static func _folder_key(folder: String) -> String:
	var text: String = folder.strip_edges()
	var start: int = 0
	while start < text.length() and (text[start].is_valid_int() or text[start] == " " or text[start] == "#" or text[start] == "-"):
		start += 1
	return TSpeciesSheets.sprite_id(text.substr(start))
