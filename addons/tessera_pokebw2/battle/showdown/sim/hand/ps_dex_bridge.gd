class_name PSDexBridge
extends RefCounted
## Bridge between the Dex resources (`dex_data/`) and the transpiled simulator: builds Showdown's raw
## data tables (`dex.data.Moves`, `Pokedex`...) lazily from the index or the `.tres` files, and binds
## the event handlers of each resource script (`on_hit` -> `onHit`, `condition__on_start` ->
## `condition.onStart`, `secondaries_0__on_hit` -> `secondaries[0].onHit`) as `JSFunction`s that take
## `battle` first.

const TABLE_NAMES: Dictionary[String, String] = {
	"abilities": "Abilities", "items": "Items", "moves": "Moves", "conditions": "Conditions",
	"types": "TypeChart", "natures": "Natures", "species": "Pokedex",
}
const DEX_DIR: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/"

static var _base_tables: Dictionary = {}
static var _index_regex: RegEx


static func load_base_tables() -> Dictionary:
	if not _base_tables.is_empty():
		return _base_tables.duplicate()
	var tables: Dictionary = {"Scripts": {"gen": 9}}
	for table: String in TABLE_NAMES:
		tables[TABLE_NAMES[table]] = PSLazyTable.new(_entry_loader(table),
			ordered_ids(TABLE_NAMES[table], Array(BattleDex.get_all_ids(table))))
	var species_ids: Array = ordered_ids("FormatsData", Array(BattleDex.get_all_ids("species")))
	tables["FormatsData"] = PSLazyTable.new(_derived_loader("FormatsData", _formats_data_of), null,
		func() -> Array: return species_ids)
	tables["Learnsets"] = PSLazyTable.new(_derived_loader("Learnsets", _learnset_of), null,
		_derived_ids("Learnsets", _all_learnset_ids))
	tables["PokemonGoData"] = PSLazyTable.new(_none, null, _no_ids)
	_base_tables = tables
	return tables.duplicate()


static func release() -> void:
	_base_tables = {}
	PSDexIndex.release()


static func load_all_base_tables() -> Dictionary:
	var lazy: Dictionary = load_base_tables()
	var out: Dictionary = {}
	for key: Variant in lazy:
		if lazy[key] is PSLazyTable:
			var table: PSLazyTable = lazy[key]
			var plain: Dictionary = {}
			for id: Variant in table._js_keys():
				plain[id] = table._js_get(id)
			out[key] = plain
		else:
			out[key] = lazy[key]
	return out


static func source_path(table: String, id: String) -> String:
	return DEX_DIR + "%s/%s.tres" % [table, id]


## The entry's data from the index; null when there is none, its source changed, or the project
## changes or makes that species, or an item whose Mega Evolutions it changes (`TSpeciesOverrides`:
## then the `.tres`, with the project's data laid over it, is read instead).
static func index_entry(showdown_table: String, table: String, id: String) -> Variant:
	var index: PSDexIndex = PSDexIndex.get_index()
	if index == null:
		return null
	if table == "species" and not TSpeciesOverrides.data(id).is_empty():
		return null
	if table == "items" and TSpeciesOverrides.mega_stones().has(id):
		return null
	var entries: Dictionary = index.tables.get(showdown_table, {})
	if not entries.has(id):
		return null
	var entry: Array = entries[id]
	var source: String = source_path(table, id)
	if FileAccess.file_exists(source) and FileAccess.get_md5(source) != String(entry[2]):
		return null
	var data: Variant = bytes_to_var(entry[0])
	for path: Variant in entry[1]:
		_set_at(data, path as Array, JSFunction.new(Callable(PSDeferredHandler.new(table, id, path as Array), &"run"), true))
	return data


static func _set_at(root: Variant, path: Array, value: Variant) -> void:
	var target: Variant = root
	for i: int in path.size() - 1:
		target = target[path[i]]
	target[path[path.size() - 1]] = value


static func ordered_ids(showdown_table: String, ids: Array) -> Array:
	var index: PSDexIndex = PSDexIndex.get_index()
	var order: Array = (index.tables.get(showdown_table, {}) as Dictionary).keys() if index != null else []
	var present: Dictionary = {}
	for id: Variant in ids:
		present[String(id)] = true
	var out: Array = []
	for id: Variant in order:
		if present.has(String(id)):
			out.append(String(id))
			present.erase(String(id))
	var rest: Array = present.keys()
	rest.sort()
	return out + rest


static func _entry_loader(table: String) -> Callable:
	return func(id: String) -> Variant:
		var data: Variant = index_entry(TABLE_NAMES[table], table, id)
		if data != null:
			return data
		var resource: BattleDexEntry = BattleDex._fetch(table, id)
		if resource == null:
			return null
		return entry_data(table, resource)


static func _derived_loader(name: String, slow: Callable) -> Callable:
	return func(id: String) -> Variant:
		var data: Variant = index_entry(name, "species", id)
		if data != null:
			return data
		return slow.call(id)


## Showdown's FormatsData: Tessera keeps no tiers (`tools/pokebw2/battle/trim_species_data.gd`), but
## the simulator's species lookup (`PSDexSpecies.getByID`) stops on a form whose base species has
## no entry, so each species that had one has this one instead (the index keeps them). A cosmetic
## form has none: its lookup takes another way, which builds its name. Tiers only matter to team
## validation and the Tier Shift rule, which Tessera's battles do not use.
const FORMATS_ENTRY: Dictionary = {"tier": "Untiered"}


## FormatsData of a species the index does not have (one a project made): `FORMATS_ENTRY`, none for
## a cosmetic form.
static func _formats_data_of(id: String) -> Variant:
	var species: BattleSpecies = _species(id)
	if species == null or bool(species.extra.get("isCosmeticForme", false)):
		return null
	return FORMATS_ENTRY.duplicate()



## Showdown's PokemonGoData: Tessera keeps none, so it is empty; only team validation reads it.
static func _none(_id: String) -> Variant:
	return null


static func _no_ids() -> Array:
	return []


static func _species(id: String) -> BattleSpecies:
	return BattleDex._fetch("species", id) as BattleSpecies



static func _learnset_of(id: String) -> Variant:
	var species: BattleSpecies = _species(id)
	if species != null:
		if species.learnset.is_empty() and species.learnset_data.is_empty():
			return null
		var learnset: Dictionary = species.learnset_data.duplicate(true)
		if not species.learnset.is_empty():
			var plain: Dictionary = {}
			for move: Variant in species.learnset:
				plain[String(move)] = Array(species.learnset[move])
			learnset["learnset"] = plain
		return learnset
	var owner: BattleSpecies = _prefix_owner(id)
	if owner != null and owner.orphan_learnsets.has(id):
		return (owner.orphan_learnsets[id] as Dictionary).duplicate(true)
	return null



static func _prefix_owner(id: String) -> BattleSpecies:
	var best: String = ""
	for species_id: Variant in BattleDex.get_all_ids("species"):
		var text: String = String(species_id)
		if text != id and id.begins_with(text) and text.length() > best.length():
			best = text
	return _species(best) if not best.is_empty() else null


static func _derived_ids(name: String, slow: Callable) -> Callable:
	return func() -> Array:
		var index: PSDexIndex = PSDexIndex.get_index()
		if index != null and index.tables.has(name):
			return (index.tables[name] as Dictionary).keys()
		return slow.call()


static func _all_learnset_ids() -> Array:
	var out: Array = []
	for species_id: Variant in BattleDex.get_all_ids("species"):
		var species: BattleSpecies = _species(String(species_id))
		if not species.learnset.is_empty() or not species.learnset_data.is_empty():
			out.append(String(species_id))
		for learnset_id: Variant in species.orphan_learnsets:
			out.append(String(learnset_id))
	return out




static func base_table(data_type: String) -> Variant:
	match data_type:
		"Rulesets":
			return PSRulesets.Rulesets
		"Scripts":
			return {"gen": 9}
	return load_base_tables().get(data_type)


static func entry_data(table: String, resource: BattleDexEntry) -> Dictionary:
	var data: Dictionary = BattleDexSchema.to_showdown(table, resource)
	if table == "types":
		data.erase("name")
	if resource is BattleEventEffect:
		attach_handlers(resource as BattleEventEffect, data)
	return data


static func attach_handlers(resource: BattleEventEffect, data: Dictionary) -> void:
	_attach_object(resource, data)
	for component: BattleEffect in resource.effects:
		if component == null:
			continue
		_attach_object(component, data)
		for key: Variant in component.event_priorities:
			if not data.has(String(key)):
				data[String(key)] = component.event_priorities[key]
	if "condition" in resource and resource.get("condition") is BattleCondition and data.has("condition"):
		attach_handlers(resource.get("condition") as BattleCondition, data["condition"] as Dictionary)
	if resource is BattleMove:
		var move: BattleMove = resource
		var key: String = "secondary" if move.single_secondary else "secondaries"
		for i: int in move.secondaries.size():
			var secondary: BattleSecondary = move.secondaries[i]
			if secondary != null and secondary.has_method(&"on_hit"):
				var target: Variant = data.get(key)
				if target is Array:
					target = target[i]
				if target is Dictionary:
					_set_handler(target as Dictionary, "onHit", JSFunction.new(Callable(secondary, &"on_hit")))


static func _attach_object(object: Object, data: Dictionary) -> void:
	var script: Script = object.get_script()
	if script == null:
		return
	for method: Dictionary in script.get_script_method_list():
		var method_name: String = method["name"]
		var path: Array = _handler_path(method_name)
		if path.is_empty():
			continue
		var target: Variant = data
		var found: bool = true
		for i: int in path.size() - 1:
			target = _child(target, path[i])
			if target == null:
				found = false
				break
		if found:
			_set_handler(target as Dictionary, path[path.size() - 1], JSFunction.new(Callable(object, method_name)))


static func _handler_path(method: String) -> Array:
	var parts: PackedStringArray = method.split("__")
	var last: String = parts[parts.size() - 1]
	var event: String = String(BattleEvents.event_name(StringName(last)))
	if event.is_empty():
		if parts.size() == 1:
			return []
		event = last.to_camel_case()
	if _index_regex == null:
		_index_regex = RegEx.create_from_string("^(.*)_(\\d+)$")
	var out: Array = []
	for i: int in parts.size() - 1:
		var part: String = parts[i]
		var indexed: RegExMatch = _index_regex.search(part)
		if indexed != null:
			out.append(indexed.get_string(1))
			out.append(int(indexed.get_string(2)))
		else:
			out.append(part)
	out.append(event)
	return out


static func _child(target: Variant, key: Variant) -> Variant:
	if target is Array:
		return target[key] if key is int and key < (target as Array).size() else null
	if target is Dictionary:
		var dictionary: Dictionary = target
		if not dictionary.has(key):
			if key is String and key in ["condition", "self", "secondary", "fling"]:
				dictionary[key] = {}
			else:
				return null
		return dictionary[key]
	return null


static func _set_handler(target: Dictionary, event: String, handler: JSFunction) -> void:
	if target.has(event) and target[event] is JSFunction:
		var first: JSFunction = target[event]
		target[event] = JSFunction.new(Callable(HandlerChain.new(first, handler), &"run"), true)
	else:
		target[event] = handler


class HandlerChain:
	extends RefCounted
	var first: JSFunction
	var second: JSFunction

	func _init(first_handler: JSFunction, second_handler: JSFunction) -> void:
		first = first_handler
		second = second_handler

	func run(this_arg: Variant, ...args: Array) -> Variant:
		var result: Variant = first.invoke(this_arg, args)
		if result != null and not args.is_empty():
			args = args.duplicate()
			args[0] = result
		var second_result: Variant = second.invoke(this_arg, args)
		return second_result if second_result != null else result
