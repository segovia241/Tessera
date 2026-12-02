class_name BattleDex
extends RefCounted

const DEX_DIR: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data"
const TABLES: Array[String] = ["types", "natures", "abilities", "items", "conditions", "moves", "species"]

static var root: String = DEX_DIR

static var _ids: Dictionary = {}
## Entries already looked up, by root, table and key as given (null for a key with no entry): like
## pokeemerald's static tables, a second look is a dictionary read, not a trip to the file system.
static var _entries: Dictionary = {}
static var _entries_root: String = ""


static func get_species(key: Variant) -> BattleSpecies:
	return _fetch("species", key) as BattleSpecies


static func get_move(key: Variant) -> BattleMove:
	return _fetch("moves", key) as BattleMove


static func get_ability(key: Variant) -> BattleAbility:
	return _fetch("abilities", key) as BattleAbility


static func get_item(key: Variant) -> BattleItem:
	return _fetch("items", key) as BattleItem


static func get_type(key: Variant) -> BattleType:
	return _fetch("types", key) as BattleType


static func get_nature(key: Variant) -> BattleNature:
	return _fetch("natures", key) as BattleNature


static func get_condition(key: Variant) -> BattleCondition:
	return _fetch("conditions", key) as BattleCondition


static func entry_path(table_name: String, key: Variant) -> String:
	return root.path_join(table_name).path_join(BattleUtils.to_id(key) + ".tres")


static func get_all_ids(table_name: String) -> PackedStringArray:
	if not _ids.has(table_name):
		var ids: PackedStringArray = PackedStringArray()
		var dir: String = root.path_join(table_name)
		if DirAccess.dir_exists_absolute(dir):
			for f: String in ResourceLoader.list_directory(dir):
				if f.get_extension() in ["tres", "res"]:
					ids.append(f.get_basename())
		if table_name == "species":
			for own: String in TSpeciesOverrides.new_ids():
				if not ids.has(own):
					ids.append(own)
		ids.sort()
		_ids[table_name] = ids
	return _ids[table_name]


static func get_all(table_name: String) -> Array[BattleDexEntry]:
	var out: Array[BattleDexEntry] = []
	for id: String in get_all_ids(table_name):
		var e: BattleDexEntry = _fetch(table_name, id)
		if e != null:
			out.append(e)
	return out


static func get_all_types() -> Array[BattleType]:
	var out: Array[BattleType] = []
	out.assign(get_all("types"))
	return out


static func get_all_natures() -> Array[BattleNature]:
	var out: Array[BattleNature] = []
	out.assign(get_all("natures"))
	return out


static func get_callback_names(table_name: String, key: Variant) -> PackedStringArray:
	var e: BattleEventEffect = _fetch(table_name, key) as BattleEventEffect
	return e.pending_callbacks if e != null else PackedStringArray()


static func clear_cache() -> void:
	_ids.clear()


static func _fetch(table_name: String, key: Variant) -> BattleDexEntry:
	if _entries_root != root:
		_entries.clear()
		_entries_root = root
	var table: Dictionary = _entries.get(table_name, {})
	if table.is_empty():
		_entries[table_name] = table
	if key is String or key is StringName:
		if table.has(key):
			return table[key]
		var found: BattleDexEntry = _load_entry(table_name, key)
		table[key] = found
		return found
	return _load_entry(table_name, key)


## Drops the entries looked up so far (after the dex files changed).
static func forget() -> void:
	_entries.clear()
	_ids.clear()
	TSpeciesOverrides.forget()


static func _load_entry(table_name: String, key: Variant) -> BattleDexEntry:
	var id: String = BattleUtils.to_id(key)
	if id.is_empty():
		return null
	var path: String = entry_path(table_name, id)
	var entry: BattleDexEntry = load(path) as BattleDexEntry if ResourceLoader.exists(path) else null
	if entry != null and entry.id.is_empty():
		entry.id = StringName(id)
	if table_name == "species" and root == DEX_DIR:
		return TSpeciesOverrides.resolve(id, entry as BattleSpecies)
	if table_name == "items" and root == DEX_DIR:
		return TSpeciesOverrides.resolve_item(id, entry as BattleItem)
	return entry
