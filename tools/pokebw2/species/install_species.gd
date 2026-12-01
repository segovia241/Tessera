extends SceneTree
## Puts the species built by `build_species_from_pokeapi.gd` in the battle Dex in place of the ones
## there, and rewrites the index's species tables from them so the simulator reads them from the
## index, not file by file: `Pokedex` (each species in Showdown's form, `BattleDexSchema.to_showdown`),
## `Learnsets` and `FormatsData` (`PSDexBridge.FORMATS_ENTRY` for every species but a cosmetic form),
## each entry with its file's md5, in Showdown's order (by number, a species before its forms). The
## index's other tables stay. Usage: `godot --headless --path . -s
## res://tools/pokebw2/species/install_species.gd -- <folder of the built species>`.

const DEX_DIR: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/"
const SPECIES_DIR: String = DEX_DIR + "species"
const INDEX_FILE: String = DEX_DIR + "index.res"
## Left in the Dex when its species come from PokéAPI: `extract_showdown_layer.gd` refuses to run on
## them (it compares with Showdown's), and `import_showdown_export.gd` removes it.
const SOURCE_MARK: String = DEX_DIR + "species_source.json"


func _initialize() -> void:
	var source: String = OS.get_cmdline_user_args()[0]
	var target: String = ProjectSettings.globalize_path(SPECIES_DIR)
	var removed: int = 0
	for file: String in DirAccess.get_files_at(target):
		if file.get_extension() == "tres":
			DirAccess.remove_absolute(target.path_join(file))
			removed += 1
	var copied: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(source):
		if file.get_extension() == "tres":
			DirAccess.copy_absolute(source.path_join(file), target.path_join(file))
			copied.append(file.get_basename())
	print("install_species: %d species files removed, %d put in place" % [removed, copied.size()])
	var entries: Array = []
	for id: String in copied:
		var species: BattleSpecies = ResourceLoader.load(SPECIES_DIR.path_join(id + ".tres"), "", ResourceLoader.CACHE_MODE_IGNORE) as BattleSpecies
		if species != null:
			entries.append([species.num, 0 if species.base_species.is_empty() or species.base_species == species.name else 1, id, species])
	entries.sort_custom(func(a: Array, b: Array) -> bool:
		if int(a[0]) != int(b[0]):
			return int(a[0]) < int(b[0])
		if int(a[1]) != int(b[1]):
			return int(a[1]) < int(b[1])
		return str(a[2]) < str(b[2]))
	var index: PSDexIndex = ResourceLoader.load(INDEX_FILE, "", ResourceLoader.CACHE_MODE_IGNORE) as PSDexIndex
	if index == null:
		push_error("install_species: cannot read %s" % INDEX_FILE)
		quit(1)
		return
	var pokedex: Dictionary = {}
	var learnsets: Dictionary = {}
	var formats: Dictionary = {}
	for entry: Array in entries:
		var id: String = str(entry[2])
		var species: BattleSpecies = entry[3] as BattleSpecies
		var md5: String = FileAccess.get_md5(SPECIES_DIR.path_join(id + ".tres"))
		pokedex[id] = [var_to_bytes(BattleDexSchema.to_showdown("species", species)), [], md5]
		if not species.learnset.is_empty():
			var plain: Dictionary = {}
			for move: StringName in species.learnset:
				plain[String(move)] = Array(species.learnset[move])
			learnsets[id] = [var_to_bytes({"learnset": plain}), [], md5]
		if not bool(species.extra.get("isCosmeticForme", false)):
			formats[id] = [var_to_bytes(PSDexBridge.FORMATS_ENTRY.duplicate()), [], md5]
	var tables: Dictionary = index.tables
	tables["Pokedex"] = pokedex
	tables["Learnsets"] = learnsets
	tables["FormatsData"] = formats
	index.tables = tables
	var uid: int = ResourceLoader.get_resource_uid(INDEX_FILE)
	var error: Error = ResourceSaver.save(index, INDEX_FILE, ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("install_species: cannot save the index (%s)" % error_string(error))
		quit(1)
		return
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(INDEX_FILE, uid)
	var mark: FileAccess = FileAccess.open(SOURCE_MARK, FileAccess.WRITE)
	mark.store_string(JSON.stringify({"species": "pokeapi", "tool": "tools/pokebw2/species/install_species.gd", "count": copied.size()}, "\t") + "\n")
	mark.close()
	print("install_species: index: %d species, %d learnsets, %d formats entries" % [pokedex.size(), learnsets.size(), formats.size()])
	quit()
