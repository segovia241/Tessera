extends TTest
## The battle Dex's species as `tools/pokebw2/species/install_species.gd` leaves them: every species
## file has its index entry (`dex_data/index.res`) with the file's md5, so the simulator reads it
## from the index; `FormatsData` has every species but the cosmetic forms; the entries hold what the
## files hold (`BattleDexSchema.to_showdown`); a species with a learnset has its `Learnsets` entry;
## `species_source.json` says they come from PokéAPI.

const SPECIES_DIR: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/species"
const SOURCE_MARK: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/species_source.json"
## Every how many species the entry's data is compared whole (all of them are loaded otherwise).
const SAMPLE_EVERY: int = 10


func run() -> void:
	var index: PSDexIndex = PSDexIndex.get_index()
	check(index != null, "the index is there")
	if index == null:
		return
	var pokedex: Dictionary = index.tables.get("Pokedex", {}) as Dictionary
	var learnsets: Dictionary = index.tables.get("Learnsets", {}) as Dictionary
	var formats: Dictionary = index.tables.get("FormatsData", {}) as Dictionary
	var files: PackedStringArray = PackedStringArray()
	for file: String in DirAccess.get_files_at(SPECIES_DIR):
		if file.get_extension() == "tres":
			files.append(file.get_basename())
	var missing: PackedStringArray = PackedStringArray()
	var stale: PackedStringArray = PackedStringArray()
	var formats_wrong: PackedStringArray = PackedStringArray()
	var learnsets_missing: PackedStringArray = PackedStringArray()
	var data_wrong: PackedStringArray = PackedStringArray()
	for i: int in files.size():
		var id: String = files[i]
		var path: String = SPECIES_DIR.path_join(id + ".tres")
		if not pokedex.has(id):
			missing.append(id)
			continue
		if str((pokedex[id] as Array)[2]) != FileAccess.get_md5(path):
			stale.append(id)
		if i % SAMPLE_EVERY != 0:
			continue
		var species: BattleSpecies = BattleDex.get_species(id)
		var cosmetic: bool = bool(species.extra.get("isCosmeticForme", false))
		if formats.has(id) == cosmetic:
			formats_wrong.append(id)
		if not species.learnset.is_empty() and not learnsets.has(id):
			learnsets_missing.append(id)
		var stored: Variant = bytes_to_var((pokedex[id] as Array)[0])
		if JSON.stringify(stored, "", true) != JSON.stringify(BattleDexSchema.to_showdown("species", species), "", true):
			data_wrong.append(id)
	check(files.size() > 1400, "the species files are there (%d)" % files.size())
	check(missing.is_empty(), "every species file has its index entry (missing: %s)" % [missing])
	check(stale.is_empty(), "with the file's md5, so the index serves it (stale: %s)" % [stale.slice(0, 10)])
	check(pokedex.size() == files.size(), "and no entry without a file (%d entries, %d files)" % [pokedex.size(), files.size()])
	check(formats_wrong.is_empty(), "FormatsData for every species but the cosmetic forms (wrong: %s)" % [formats_wrong])
	check(learnsets_missing.is_empty(), "a learnset entry for every species with a learnset (missing: %s)" % [learnsets_missing])
	check(data_wrong.is_empty(), "each entry holds what its file holds (differ: %s)" % [data_wrong])
	check(not formats.has("vivillonpolar") and formats.has("vivillon") and formats.has("charizardmegax"), "Vivillon's cosmetic Polar pattern has none")
	check(PSDexBridge.index_entry("Pokedex", "species", "charizard") != null, "the simulator reads Charizard from the index")
	var mark: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOURCE_MARK)) if FileAccess.file_exists(SOURCE_MARK) else null
	check(mark is Dictionary and (mark as Dictionary).get("species") == "pokeapi" and int((mark as Dictionary).get("count", 0)) == files.size(),
		"species_source.json says they come from PokéAPI (%s)" % [mark])
