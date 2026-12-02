class_name TSpeciesOverrides
extends RefCounted
## A project's own species data (the editor's Creatures module): `DIR/<id>.json`, one file per
## species, holding only what the project changes. `BattleDex` lays it over the species it loads, and
## a file with `"new": true` is a species of the project's own (a fakemon), built from it whole: from
## its `showdown` entry when it has one (a species or form brought from PokéAPI, `TSpeciesBuilder`),
## else from its fields.
##
## Fields: `name` and `num` (a new species), `types` (type names), `base_stats` (`hp`, `atk`, `def`,
## `spa`, `spd`, `spe`), `abilities` (`{"0": id, "1": id, "H": id}`), `height_m`, `weight_kg`,
## `color`, `gender` ("M", "F", "N" for one gender only, "" by ratio), `gender_ratio`
## (`{"M": 0.5, "F": 0.5}`), `egg_groups`, the evolution fields as the Dex's (`prevo`, `evos`,
## `evo_type`, `evo_level`, `evo_item`, `evo_move`, `evo_condition`), `learnset`
## (`{"levelup": [[level, move id], ...], "tm": [...], "egg": [...], "tutor": [...]}`, which replaces
## the species' whole learnset), and B2W2's data the Dex lacks: `catch_rate`, `base_exp`, `ev_yield`
## (`{stat: points}`, `TBw2SpeciesData`) and `growth` (a `TPokemonGrowth` curve). `evo_region`: the
## region whose maps this evolution happens on (the Dex's `evoRegion`, "" for any). On a Mega form,
## `required_item` (the item's name) is the Mega Stone it Mega Evolves with.
##
## Mega Evolutions: the battle simulator takes a Mega from the stone (`megaStone`: base species to
## Mega form), so the stones are laid over too (`resolve_item`, from `mega_stones`): a Mega form of the
## project's own (a `new` file whose `showdown` entry has a `Mega` forme and `requiredItem`, made in
## the Creatures module's Mega page) is added to its stone, and a Tessera Mega given another
## `required_item` moves from its stone to that one.

const DIR: String = "res://data/species"
## The generation the project's learnset entries are written as: the newest, the one
## `TPokemon.level_up_moves` reads first.
const LEARNSET_GEN: String = "9"

static var _cache: Dictionary[String, Dictionary] = {}
static var _new_ids: PackedStringArray = PackedStringArray()
static var _listed: bool = false
static var _megas: Dictionary[String, Dictionary] = {}
static var _megas_read: bool = false


## The project's data for a species id (empty when it changes nothing).
static func data(id: String) -> Dictionary:
	var key: String = BattleUtils.to_id(id)
	if key.is_empty():
		return {}
	if not _cache.has(key):
		var found: Dictionary = {}
		var file: String = DIR.path_join(key + ".json")
		if FileAccess.file_exists(file):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
			if parsed is Dictionary:
				found = parsed as Dictionary
		_cache[key] = found
	return _cache[key]


## The ids of the project's own species (files with `"new": true`), sorted.
static func new_ids() -> PackedStringArray:
	if not _listed:
		_listed = true
		_new_ids = PackedStringArray()
		if not DirAccess.dir_exists_absolute(DIR):
			return _new_ids
		for file: String in DirAccess.get_files_at(DIR):
			if file.get_extension() == "json" and bool(data(file.get_basename()).get("new", false)):
				_new_ids.append(file.get_basename())
		_new_ids.sort()
	return _new_ids


## Forgets what was read (after the files changed).
static func forget() -> void:
	_megas.clear()
	_megas_read = false
	_cache.clear()
	_new_ids = PackedStringArray()
	_listed = false


## The species `id` with the project's data laid over it: `entry` itself when the project changes
## nothing, a copy with the changes, or a species built from the file for a new one (null when there
## is neither).
static func resolve(id: String, entry: BattleSpecies) -> BattleSpecies:
	var changes: Dictionary = data(id)
	if changes.is_empty():
		return entry
	return resolve_with(id, entry, changes)


## `resolve` with the project's data given (`changes`): a new species whose file holds `showdown` (a
## whole entry in Showdown's form, as `TSpeciesBuilder` makes it from PokéAPI: a form keeps what
## brings it on) is built from it with `BattleDexSchema.to_resource`, its learnset given as
## Showdown's sources; the other fields of the file are then laid over.
static func resolve_with(id: String, entry: BattleSpecies, changes: Dictionary) -> BattleSpecies:
	var species: BattleSpecies = null
	if entry != null and not bool(changes.get("new", false)):
		species = entry.duplicate() as BattleSpecies
	elif changes.get("showdown") is Dictionary:
		species = from_showdown(id, changes["showdown"] as Dictionary)
	elif bool(changes.get("new", false)):
		species = BattleSpecies.new()
		species.id = StringName(BattleUtils.to_id(id))
		species.name = str(changes.get("name", id))
		species.num = int(changes.get("num", 0))
		species.gen = 5
	if species == null:
		return entry
	apply(species, changes)
	return species


## A species built from an entry in Showdown's form (with its learnset as {move: [sources]}).
static func from_showdown(id: String, raw: Dictionary) -> BattleSpecies:
	var entry: Dictionary = raw.duplicate(true)
	var learnset: Dictionary = entry.get("learnset", {}) as Dictionary
	entry.erase("learnset")
	var species: BattleSpecies = BattleSpecies.new()
	var ref: Callable = func(table: String, value: Variant) -> Variant:
		if table == "types":
			return BattleDex.get_type(str(value))
		return BattleDex.get_ability(str(value))
	BattleDexSchema.to_resource("species", BattleUtils.to_id(id), entry, species, {}, ref)
	var typed: Dictionary[StringName, PackedStringArray] = {}
	for move: String in learnset:
		typed[StringName(move)] = PackedStringArray(learnset[move] as Array)
	species.learnset = typed
	return species


## Sets the fields `changes` names on `species`.
static func apply(species: BattleSpecies, changes: Dictionary) -> void:
	if changes.has("name") and bool(changes.get("new", false)):
		species.name = str(changes["name"])
	if changes.has("num"):
		species.num = int(changes["num"])
	if changes.has("types"):
		var types: Array[BattleType] = []
		for type_name: Variant in changes["types"] as Array:
			var type: BattleType = BattleDex.get_type(str(type_name))
			if type != null:
				types.append(type)
		species.types = types
	if changes.has("base_stats"):
		var stats: Dictionary[String, int] = species.base_stats.duplicate()
		for stat: Variant in changes["base_stats"] as Dictionary:
			stats[str(stat)] = int((changes["base_stats"] as Dictionary)[stat])
		species.base_stats = stats
	if changes.has("abilities"):
		var abilities: Dictionary[String, BattleAbility] = {}
		for slot: Variant in changes["abilities"] as Dictionary:
			var ability: BattleAbility = BattleDex.get_ability(str((changes["abilities"] as Dictionary)[slot]))
			if ability != null:
				abilities[str(slot)] = ability
		species.abilities = abilities
	if changes.has("base_stats") or changes.has("types") or changes.has("abilities"):
		if not species.raw_keys.is_empty() and not species.raw_keys.has("baseStats"):
			species.raw_keys = species.raw_keys.duplicate()
			species.raw_keys.append("baseStats")
	for key: String in ["height_m", "weight_kg"]:
		if changes.has(key):
			species.set(key, float(changes[key]))
	for key: String in ["color", "gender", "prevo", "evo_type", "evo_item", "evo_move", "evo_condition"]:
		if changes.has(key):
			species.set(key, str(changes[key]))
	if changes.has("required_item"):
		species.required_item = str(changes["required_item"])
	if changes.has("evo_region"):
		var extra: Dictionary = species.extra.duplicate()
		if str(changes["evo_region"]).is_empty():
			extra.erase("evoRegion")
		else:
			extra["evoRegion"] = str(changes["evo_region"])
		species.extra = extra
	if changes.has("evo_level"):
		species.evo_level = int(changes["evo_level"])
	if changes.has("gender_ratio"):
		var ratio: Dictionary[String, float] = {}
		for side: Variant in changes["gender_ratio"] as Dictionary:
			ratio[str(side)] = float((changes["gender_ratio"] as Dictionary)[side])
		species.gender_ratio = ratio
	for key: String in ["egg_groups", "evos"]:
		if changes.has(key):
			var values: PackedStringArray = PackedStringArray()
			for value: Variant in changes[key] as Array:
				values.append(str(value))
			species.set(key, values)
	if changes.has("learnset"):
		species.learnset = learnset_of(changes["learnset"] as Dictionary)


## The Mega Stones the project changes: {item id: {base species: Mega form, or "" when the project
## took that species' Mega off the item}}.
static func mega_stones() -> Dictionary[String, Dictionary]:
	if _megas_read:
		return _megas
	_megas_read = true
	_megas = {}
	if not DirAccess.dir_exists_absolute(DIR):
		return _megas
	for file: String in DirAccess.get_files_at(DIR):
		if file.get_extension() != "json":
			continue
		var id: String = file.get_basename()
		var changes: Dictionary = data(id)
		var raw: Dictionary = changes.get("showdown", {}) as Dictionary if changes.get("showdown") is Dictionary else {}
		if bool(changes.get("new", false)) and str(raw.get("forme", "")).begins_with("Mega"):
			var item: String = str(changes.get("required_item", raw.get("requiredItem", "")))
			if not item.is_empty():
				_mega_on(BattleUtils.to_id(item), str(raw.get("baseSpecies", "")), str(raw.get("name", changes.get("name", id))))
		elif changes.has("required_item"):
			var path: String = BattleDex.entry_path("species", id)
			var original: BattleSpecies = load(path) as BattleSpecies if ResourceLoader.exists(path) else null
			if original == null or not original.forme.begins_with("Mega"):
				continue
			var old_item: String = BattleUtils.to_id(original.required_item)
			var new_item: String = BattleUtils.to_id(str(changes["required_item"]))
			if old_item != new_item:
				if not old_item.is_empty() and not (_megas.get(old_item, {}) as Dictionary).has(original.base_species):
					_mega_on(old_item, original.base_species, "")
				if not new_item.is_empty():
					_mega_on(new_item, original.base_species, original.name)
	return _megas


static func _mega_on(item: String, base: String, form: String) -> void:
	if not _megas.has(item):
		_megas[item] = {}
	(_megas[item] as Dictionary)[base] = form


## The item `id` with the project's Mega Evolutions laid over it (`mega_stones`): `item` itself when
## the project changes none, else a copy whose `mega_stone` and `item_user` have them.
static func resolve_item(id: String, item: BattleItem) -> BattleItem:
	var changes: Dictionary = mega_stones().get(BattleUtils.to_id(id), {}) as Dictionary
	if changes.is_empty() or item == null:
		return item
	var out: BattleItem = item.duplicate() as BattleItem
	var stones: Dictionary[String, String] = out.mega_stone.duplicate()
	var users: PackedStringArray = out.item_user.duplicate()
	for base: Variant in changes:
		var form: String = str(changes[base])
		if form.is_empty():
			stones.erase(str(base))
			users.erase(str(base))
		else:
			stones[str(base)] = form
			if not users.has(str(base)):
				users.append(str(base))
	out.mega_stone = stones
	out.item_user = users
	var keys: PackedStringArray = out.raw_keys.duplicate()
	for key: String in ["megaStone", "itemUser"]:
		if not keys.is_empty() and not keys.has(key):
			keys.append(key)
	out.raw_keys = keys
	return out


## A learnset in the Dex's form from the project's (`levelup` [level, move] pairs, `tm`, `egg` and
## `tutor` move lists), every entry of generation `LEARNSET_GEN`.
static func learnset_of(lists: Dictionary) -> Dictionary[StringName, PackedStringArray]:
	var out: Dictionary[StringName, PackedStringArray] = {}
	for pair: Variant in lists.get("levelup", []) as Array:
		var move: StringName = StringName(str((pair as Array)[1]))
		_add_source(out, move, "%sL%d" % [LEARNSET_GEN, int((pair as Array)[0])])
	for list: Array in [["tm", "M"], ["egg", "E"], ["tutor", "T"]]:
		for move: Variant in lists.get(str(list[0]), []) as Array:
			_add_source(out, StringName(str(move)), LEARNSET_GEN + str(list[1]))
	return out


static func _add_source(into: Dictionary[StringName, PackedStringArray], move: StringName, source: String) -> void:
	if not into.has(move):
		into[move] = PackedStringArray()
	into[move].append(source)
