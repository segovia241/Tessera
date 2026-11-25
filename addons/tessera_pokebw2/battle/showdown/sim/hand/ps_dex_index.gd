class_name PSDexIndex
extends Resource
## The Dex index (`dex_data/index.res`): per Showdown table ("Moves", "Pokedex"...) and entry id,
## `[var_to_bytes(raw data without handlers), handler paths, md5 of the source .tres]`, keys in
## Showdown's order. Written by `tools/pokebw2/battle/import_showdown_export.gd`; read by `PSDexBridge`.

const PATH: String = "res://addons/tessera_pokebw2/battle/showdown/dex_data/index.res"

@export var tables: Dictionary = {}

static var _instance: PSDexIndex
static var _checked: bool = false


static func get_index() -> PSDexIndex:
	if not _checked:
		_checked = true
		if ResourceLoader.exists(PATH):
			_instance = load(PATH) as PSDexIndex
	return _instance


static func release() -> void:
	_instance = null
	_checked = false
