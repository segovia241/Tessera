extends SceneTree
## Fills the `overrides` and `own` parts of the Showdown layer (`TShowdownLayer.FILE`) from the
## battle Dex's species as Showdown gave them, keeping its hand-written `names`: it builds every
## species from PokéAPI without the layer (`TSpeciesBuilder.use_layer` off) and compares each entry
## with Showdown's (both `BattleDexSchema.to_showdown`). Every key that differs goes to `overrides`
## with Showdown's value (`null` when Showdown has none), but the data PokéAPI has newer
## (`POKEAPI_WINS`) when PokéAPI has it (Pikachu-Spiky-eared and Vivillon's Fancy pattern have no
## stats of their own there); the moves Showdown's species learns in the same generation and PokéAPI
## lacks go to `learnsetExtra` (`learnset_extra`; all of them for a form PokéAPI has no moves for),
## and a form Showdown gives no learnset of its own (it learns its species') gets `learnset` `null`;
## every Showdown species PokéAPI does not give is kept whole in `own`. So the layer
## is exactly what Showdown has and PokéAPI lacks, whatever Showdown adds. Run it before the Dex's
## species are replaced by PokéAPI's.
## Usage: `godot --headless --path . -s res://tools/pokebw2/species/extract_showdown_layer.gd -- [cache folder]`
## (the cache of `TPokeApi`, so answers already asked for are not asked again).

## Where PokéAPI's value stands when Showdown's differs: its newer numbers (Dialga's Origin Forme
## weighs 848.7 kg, not 850), the egg groups of a species (Toedscool is Grass), the learnset (the
## newest main game's). A form keeps Showdown's egg groups (Pikachu in a costume does not breed).
const POKEAPI_WINS: PackedStringArray = ["baseStats", "weightkg", "heightm", "learnset"]
const POKEAPI_WINS_ON_A_SPECIES: PackedStringArray = ["eggGroups"]
const LAST_SPECIES: int = 1025
const TIME_LIMIT: float = 3600.0


func _initialize() -> void:
	create_timer(TIME_LIMIT).timeout.connect(func() -> void:
		print("extract_showdown_layer: time limit reached")
		quit(1))
	_run.call_deferred()


func _run() -> void:
	if FileAccess.file_exists("res://addons/tessera_pokebw2/battle/showdown/dex_data/species_source.json"):
		push_error("extract_showdown_layer: the Dex's species already come from PokéAPI (dex_data/species_source.json); import Showdown's first (import_showdown_export.gd), or the layer would be emptied")
		quit(1)
		return
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		TPokeApi.cache_dir = args[0]
	var host: Node = Node.new()
	root.add_child(host)
	var builder: TSpeciesBuilder = TSpeciesBuilder.new(host)
	builder.use_layer = false
	var ref: Callable = func(table: String, value: Variant) -> Variant:
		if table == "types":
			return BattleDex.get_type(str(value))
		return BattleDex.get_ability(str(value))
	var overrides: Dictionary = {}
	var reached: Dictionary[String, bool] = {}
	for number: int in range(1, LAST_SPECIES + 1):
		var entries: Dictionary = await builder.build(number)
		if entries.is_empty():
			push_error("extract_showdown_layer: species %d not built (%s)" % [number, builder.api.error])
			quit(1)
			return
		for id: String in entries:
			var dex: BattleSpecies = BattleDex.get_species(id)
			if dex == null:
				continue
			reached[id] = true
			var raw: Dictionary = (entries[id] as Dictionary).duplicate(true)
			raw.erase("learnset")
			var built: BattleSpecies = BattleSpecies.new()
			BattleDexSchema.to_resource("species", id, raw, built, {}, ref)
			var mine: Dictionary = BattleDexSchema.to_showdown("species", built)
			var theirs: Dictionary = BattleDexSchema.to_showdown("species", dex)
			var is_form: bool = not dex.base_species.is_empty() and dex.base_species != dex.name
			var kept: Dictionary = {}
			for key: Variant in _keys(mine, theirs):
				var pokeapi_wins: bool = POKEAPI_WINS.has(str(key)) or (not is_form and POKEAPI_WINS_ON_A_SPECIES.has(str(key)))
				if (pokeapi_wins and mine.get(key) != null) or _same(mine.get(key), theirs.get(key)):
					continue
				kept[key] = theirs.get(key)
			var built_learnset: Dictionary = (entries[id] as Dictionary).get("learnset", {}) as Dictionary
			if dex.learnset.is_empty() and not built_learnset.is_empty():
				kept["learnset"] = null
			elif built_learnset.is_empty() and not dex.learnset.is_empty():
				kept["learnsetExtra"] = _plain(dex.learnset)
			else:
				var extra: Dictionary = learnset_extra(entries[id] as Dictionary, dex)
				if not extra.is_empty():
					kept["learnsetExtra"] = extra
			if not kept.is_empty():
				overrides[id] = kept
	var own: Dictionary = {}
	for id: String in BattleDex.get_all_ids("species"):
		var resource: BattleSpecies = BattleDex.get_species(id)
		if resource == null or reached.has(id):
			continue
		var raw: Dictionary = BattleDexSchema.to_showdown("species", resource)
		if not resource.learnset.is_empty():
			var learnset: Dictionary = {}
			for move: StringName in resource.learnset:
				learnset[String(move)] = Array(resource.learnset[move])
			raw["learnset"] = learnset
		own[id] = raw
	var layer: Dictionary = TShowdownLayer.data().duplicate(true)
	layer["overrides"] = _sorted(overrides)
	layer["own"] = _sorted(own)
	var out: FileAccess = FileAccess.open(TShowdownLayer.FILE, FileAccess.WRITE)
	out.store_string(JSON.stringify(layer, "\t", false) + "\n")
	out.close()
	var counts: Dictionary = {}
	for id: String in overrides:
		for key: Variant in overrides[id]:
			counts[key] = int(counts.get(key, 0)) + 1
	print("extract_showdown_layer: %d Showdown species reached from PokéAPI, %d with overrides, %d kept whole" % [reached.size(), overrides.size(), own.size()])
	print("extract_showdown_layer: overrides by key %s" % [counts])
	quit()


## The moves Showdown's species learns, in the generation its PokéAPI learnset is of, that PokéAPI's
## does not have (the moves later updates of a game added: Blaziken's Ember at level 1), as
## {move: [sources]}. Another generation's are not kept: PokéAPI's newer list stands (the species of
## Brilliant Diamond and Shining Pearl).
static func learnset_extra(built: Dictionary, dex: BattleSpecies) -> Dictionary:
	var mine: Dictionary = built.get("learnset", {}) as Dictionary
	if mine.is_empty() or dex.learnset.is_empty():
		return {}
	var generation: String = ""
	for move: String in mine:
		for source: Variant in mine[move]:
			generation = str(source).left(1)
			break
		break
	var out: Dictionary = {}
	for move: StringName in dex.learnset:
		for source: String in dex.learnset[move]:
			if not source.begins_with(generation) or source.length() < 2 or not (source[1] in ["L", "M", "E", "T"]):
				continue
			var have: Array = mine.get(String(move), []) as Array
			var same_kind: bool = false
			for other: Variant in have:
				same_kind = same_kind or str(other).left(2) == source.left(2)
			if not same_kind:
				if not out.has(String(move)):
					out[String(move)] = []
				(out[String(move)] as Array).append(source)
	return out


static func _plain(learnset: Dictionary[StringName, PackedStringArray]) -> Dictionary:
	var out: Dictionary = {}
	for move: StringName in learnset:
		out[String(move)] = Array(learnset[move])
	return out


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


static func _sorted(entries: Dictionary) -> Dictionary:
	var keys: Array = entries.keys()
	keys.sort()
	var out: Dictionary = {}
	for key: Variant in keys:
		out[key] = entries[key]
	return out
