extends SceneTree
## Writes wild encounter tables ([TBw2EncounterTable]) from other games' data, with
## [TBw2EncounterImport]:
##
## pokebw2 (one .tres per season when the table has seasons, `<id>_spring.tres`...):
## godot --headless --path . -s res://tools/pokebw2/import_encounters.gd -- pokebw2 <res/field/encounters/x.json> <out dir> [--id name] [--version black2|white2]
##
## pokeemerald (land Pokémon of one map, water and fishing of another or the same):
## godot --headless --path . -s res://tools/pokebw2/import_encounters.gd -- emerald <src/data/wild_encounters.json> <out.tres> --land MAP_ROUTE102 [--water MAP_PETALBURG_CITY]
##
## pokebw2's wild held items (`res/pokemon/`) as `held_items.json` for the tables' folder:
## godot --headless --path . -s res://tools/pokebw2/import_encounters.gd -- held_items <res/pokemon> <out dir>/held_items.json
##
## The demo's tables: `--demo <pokeemerald>` writes Route 102, Route 104, Petalburg Woods and the test map's into
## `templates/pokebw2/assets/encounters/`.

const DEMO_OUT: String = "res://templates/pokebw2/assets/encounters"
const DEMO_TABLES: Array[Array] = [
	["route_102", "MAP_ROUTE102", ""],
	["route_104", "MAP_ROUTE104", ""],
	["petalburg_woods", "MAP_PETALBURG_WOODS", ""],
	["test_map", "MAP_ROUTE102", "MAP_PETALBURG_CITY"],
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var code: int = _run(args)
	quit(code)


func _option(args: PackedStringArray, name: String, fallback: String = "") -> String:
	var at: int = args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else fallback


func _json(path: String) -> Dictionary:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


func _save(table: TBw2EncounterTable, path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var error: int = ResourceSaver.save(table, path)
	if error != OK:
		printerr("could not write %s (%d)" % [path, error])
		return false
	print("wrote %s (%s)" % [path, table.source])
	return true


func _run(args: PackedStringArray) -> int:
	if args.has("--demo"):
		var emerald: String = _option(args, "--demo")
		var data: Dictionary = _json(emerald.path_join("src/data/wild_encounters.json"))
		for row: Array in DEMO_TABLES:
			var table: TBw2EncounterTable = TBw2EncounterImport.from_emerald(data, String(row[1]), String(row[2]))
			if table == null or not _save(table, DEMO_OUT.path_join(String(row[0]) + ".tres")):
				return 1
		return 0
	if args.size() < 3:
		printerr("usage: pokebw2 <json> <out dir> | emerald <json> <out.tres> --land MAP | held_items <res/pokemon> <out.json> | --demo <pokeemerald>")
		return 1
	match args[0]:
		"pokebw2":
			var data: Dictionary = _json(args[1])
			var id: String = _option(args, "--id", args[1].get_file().get_basename())
			var version: String = _option(args, "--version", TBw2EncounterImport.BLACK2)
			var seasons: PackedStringArray = TBw2EncounterImport.pokebw2_seasons(data)
			for season: String in seasons:
				var table: TBw2EncounterTable = TBw2EncounterImport.from_pokebw2(data, season, version)
				var file: String = id if season == TBw2EncounterImport.ALL_YEAR else "%s_%s" % [id, season]
				if table == null or not _save(table, args[2].path_join(file + ".tres")):
					return 1
			return 0 if not seasons.is_empty() else 1
		"emerald":
			var table: TBw2EncounterTable = TBw2EncounterImport.from_emerald(_json(args[1]), _option(args, "--land"), _option(args, "--water"))
			return 0 if table != null and _save(table, args[2]) else 1
		"held_items":
			var items: Dictionary = TBw2EncounterImport.pokebw2_held_items(args[1])
			var out: FileAccess = FileAccess.open(args[2], FileAccess.WRITE)
			if out == null:
				return 1
			out.store_string(JSON.stringify(items, "\t", true))
			print("wrote %s (%d species)" % [args[2], items.size()])
			return 0
	return 1
