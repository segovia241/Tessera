extends SceneTree
## Builds the battle Dex's species from PokéAPI and the Showdown layer (`TSpeciesBuilder`) into a
## folder, as `BattleSpecies` files, and compares each with the Dex's species of the same id (both
## in Showdown's form, `BattleDexSchema.to_showdown`): which keys differ, how often, and examples.
## Usage: `godot --headless --path . -s res://tools/pokebw2/species/build_species_from_pokeapi.gd --
## <output folder> <first> <last> [cache folder] [report.json]`. Nothing in the Dex is changed.

## Keys left out of the comparison: what Tessera keeps apart from Showdown's species data.
const NOT_COMPARED: PackedStringArray = ["learnset"]
const TIME_LIMIT: float = 3600.0


func _initialize() -> void:
	create_timer(TIME_LIMIT).timeout.connect(func() -> void:
		print("build_species: time limit reached")
		quit(1))
	_run.call_deferred()


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var first: int = int(args[1])
	var last: int = int(args[2])
	if args.size() > 3:
		TPokeApi.cache_dir = args[3]
	DirAccess.make_dir_recursive_absolute(out_dir)
	var host: Node = Node.new()
	root.add_child(host)
	var builder: TSpeciesBuilder = TSpeciesBuilder.new(host)
	var ref: Callable = func(table: String, value: Variant) -> Variant:
		if table == "types":
			return BattleDex.get_type(str(value))
		return BattleDex.get_ability(str(value))
	var built: Dictionary = {}
	var failed: Array = []
	var unresolved: Array = []
	for number: int in range(first, last + 1):
		var entries: Dictionary = await builder.build(number)
		if entries.is_empty():
			failed.append([number, builder.api.error])
			continue
		for id: String in entries:
			var raw: Dictionary = (entries[id] as Dictionary).duplicate(true)
			var learnset: Dictionary = raw.get("learnset", {}) as Dictionary
			raw.erase("learnset")
			var species: BattleSpecies = BattleSpecies.new()
			BattleDexSchema.to_resource("species", id, raw, species, {}, ref)
			var typed: Dictionary[StringName, PackedStringArray] = {}
			for move: String in learnset:
				typed[StringName(move)] = PackedStringArray(learnset[move])
			species.learnset = typed
			for key: String in ["types", "abilities"]:
				if species.extra.has(key):
					unresolved.append([id, key, species.extra[key]])
			ResourceSaver.save(species, out_dir.path_join(id + ".tres"))
			built[id] = species
	var differences: Dictionary = {}
	var examples: Dictionary = {}
	var only_built: PackedStringArray = PackedStringArray()
	var only_dex: PackedStringArray = PackedStringArray()
	var same: int = 0
	for id: String in built:
		var dex: BattleSpecies = BattleDex.get_species(id)
		if dex == null or dex.name != (built[id] as BattleSpecies).name:
			only_built.append(id)
			continue
		var mine: Dictionary = BattleDexSchema.to_showdown("species", built[id] as BattleSpecies)
		var theirs: Dictionary = BattleDexSchema.to_showdown("species", dex)
		var differs: bool = false
		for key: Variant in _keys(mine, theirs):
			if NOT_COMPARED.has(str(key)) or _same(mine.get(key), theirs.get(key)):
				continue
			differs = true
			differences[key] = int(differences.get(key, 0)) + 1
			if not examples.has(key):
				examples[key] = []
			if (examples[key] as Array).size() < 6:
				(examples[key] as Array).append([id, theirs.get(key), mine.get(key)])
		same += 0 if differs else 1
	for id: String in BattleDex.get_all_ids("species"):
		var dex: BattleSpecies = BattleDex.get_species(id)
		if dex != null and dex.num >= first and dex.num <= last and not built.has(id):
			only_dex.append(id)
	var report: Dictionary = {"built": built.size(), "identical": same, "failed": failed, "unresolved": unresolved,
		"differences": differences, "examples": examples, "only_built": only_built, "only_dex": only_dex,
		"skipped_moves": builder.skipped_moves}
	if args.size() > 4:
		var file: FileAccess = FileAccess.open(args[4], FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	print("build_species: built %d, identical to the Dex %d, failed %s, unresolved %s" % [built.size(), same, failed, unresolved])
	print("build_species: keys that differ: %s" % [differences])
	print("build_species: only built %s; only in the Dex %s" % [only_built, only_dex])
	quit()


static func _keys(a: Dictionary, b: Dictionary) -> Array:
	var keys: Array = a.keys()
	for key: Variant in b:
		if not keys.has(key):
			keys.append(key)
	return keys


static func _same(a: Variant, b: Variant) -> bool:
	if (a is float or a is int) and (b is float or b is int):
		return is_equal_approx(float(a), float(b))
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)
