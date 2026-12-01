extends SceneTree
## Takes out of the battle Dex's species what Tessera does not use from Pokémon Showdown, after
## `import_showdown_export.gd` brought them:
## - the species Showdown makes up (`REMOVED_KINDS`: Create-A-Pokémon and its custom ones such as
##   MissingNo. and the Pokéstar costumes), their files and their index entries;
## - from every other species, its competitive tiers, its "not in the current game" mark and its
##   Pokémon GO data (`REMOVED_FIELDS`); the species of past games (`Past`), the new Megas
##   (`Future`) and Let's Go's partners stay;
## - the index's `PokemonGoData` table; its `FormatsData` entries keep who has one (the simulator's
##   species lookup needs it for a form's base species, and a cosmetic form must have none) with
##   `PSDexBridge.FORMATS_ENTRY` as their data; every species entry left gets the md5 of its new
##   file, so the index still serves it.
## Usage: `godot --headless --path . -s res://tools/pokebw2/battle/trim_species_data.gd`.

const DEX_DIR: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/"
const SPECIES_DIR: String = DEX_DIR + "species"
const INDEX_FILE: String = DEX_DIR + "index.res"
const REMOVED_KINDS: PackedStringArray = ["CAP", "Custom"]
const REMOVED_FIELDS: PackedStringArray = ["tier", "doubles_tier", "nat_dex_tier", "is_nonstandard", "pokemon_go", "pokemon_go_cosmetic"]
const REMOVED_TABLES: PackedStringArray = ["PokemonGoData"]
## The index tables whose entries come from a species file (`PSDexBridge`: "Pokedex", and the
## learnsets and formats data derived from the species).
const SPECIES_TABLES: PackedStringArray = ["Pokedex", "Learnsets", "FormatsData"]
const RAW_KEYS: PackedStringArray = ["tier", "doublesTier", "natDexTier", "isNonstandard"]


func _initialize() -> void:
	var removed: PackedStringArray = PackedStringArray()
	var trimmed: int = 0
	var directory: String = ProjectSettings.globalize_path(SPECIES_DIR)
	for file: String in DirAccess.get_files_at(directory):
		if file.get_extension() != "tres":
			continue
		var path: String = directory.path_join(file)
		var text: String = FileAccess.get_file_as_string(path)
		if _kind_of(text) in REMOVED_KINDS:
			DirAccess.remove_absolute(path)
			removed.append(file.get_basename())
			continue
		var kept: String = trim(text)
		if kept != text:
			var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
			out.store_string(kept)
			out.close()
			trimmed += 1
	print("trim_species_data: %d species removed, %d trimmed" % [removed.size(), trimmed])
	_trim_index(removed)
	quit()


## The species' `is_nonstandard` ("" when it has none).
static func _kind_of(text: String) -> String:
	var found: RegExMatch = RegEx.create_from_string("(?m)^is_nonstandard = \"([^\"]*)\"").search(text)
	return found.get_string(1) if found != null else ""


## A species file's text without the lines of `REMOVED_FIELDS` (a dictionary over several lines
## goes whole).
static func trim(text: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	var skipping: int = 0
	for line: String in text.split("\n"):
		if skipping > 0:
			skipping += line.count("{") + line.count("[") - line.count("}") - line.count("]")
			continue
		var key: String = line.get_slice(" = ", 0) if line.contains(" = ") else ""
		if REMOVED_FIELDS.has(key):
			skipping = line.count("{") + line.count("[") - line.count("}") - line.count("]")
			continue
		out.append(line)
	return "\n".join(out)


func _trim_index(removed: PackedStringArray) -> void:
	var index: PSDexIndex = ResourceLoader.load(INDEX_FILE, "", ResourceLoader.CACHE_MODE_IGNORE) as PSDexIndex
	if index == null:
		push_error("trim_species_data: cannot read %s" % INDEX_FILE)
		return
	var tables: Dictionary = index.tables
	for table: String in REMOVED_TABLES:
		tables.erase(table)
	var dropped: int = 0
	for table: Variant in tables:
		var entries: Dictionary = tables[table]
		for id: String in removed:
			if entries.erase(id):
				dropped += 1
	var refreshed: int = 0
	var stale: int = 0
	for table: String in SPECIES_TABLES:
		var entries: Dictionary = tables.get(table, {})
		for id: Variant in entries:
			var entry: Array = entries[id]
			var source: String = SPECIES_DIR.path_join(String(id) + ".tres")
			if not FileAccess.file_exists(source):
				stale += 1
				continue
			if table == "FormatsData":
				entry[0] = var_to_bytes(PSDexBridge.FORMATS_ENTRY.duplicate())
			if table == "Pokedex":
				var data: Variant = bytes_to_var(entry[0])
				if data is Dictionary:
					for key: String in RAW_KEYS:
						(data as Dictionary).erase(key)
					entry[0] = var_to_bytes(data)
			entry[2] = FileAccess.get_md5(source)
			refreshed += 1
	index.tables = tables
	var uid: int = ResourceLoader.get_resource_uid(INDEX_FILE)
	var error: Error = ResourceSaver.save(index, INDEX_FILE, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("trim_species_data: cannot save the index (%s)" % error_string(error))
		return
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(INDEX_FILE, uid)
	print("trim_species_data: index: %d entries of removed species dropped, %d species entries refreshed, %d without a file" % [dropped, refreshed, stale])
