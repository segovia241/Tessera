extends SceneTree
## Builds `addons/tessera_pokebw2/battle/wild/data/species.json` from the Black 2 / White 2
## decompilation's personal data (`res/pokemon/<species>/data.json`): per Showdown species id, the
## catch rate, the base experience and the six effort values (HP, Attack, Defense, Sp. Atk,
## Sp. Def, Speed). Usage:
## `godot --headless --path . -s res://tools/pokebw2/battle/build_wild_species.gd -- [pokebw2 dir]`
## The folder name without underscores is the Showdown id (`mr_mime` is `mrmime`, `nidoran_f` is
## `nidoranf`). Alternate forms (`form_N.json`) are not read: they use their base species.

const OUT_PATH: String = "res://addons/tessera_pokebw2/battle/wild/data/species.json"
const SKIPPED: PackedStringArray = ["egg", "bad_egg", "none"]
const EV_KEYS: PackedStringArray = ["hp", "attack", "defense", "special_attack", "special_defense", "speed"]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var scene_root: String = args[0] if not args.is_empty() else ProjectSettings.globalize_path("res://").path_join("../pokebw2")
	var folder: String = scene_root.path_join("res/pokemon")
	var names: PackedStringArray = DirAccess.get_directories_at(folder)
	var table: Dictionary = {}
	for name: String in names:
		if SKIPPED.has(name):
			continue
		var path: String = folder.path_join(name).path_join("data.json")
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			continue
		var data: Dictionary = parsed as Dictionary
		var row: Array = [int(data.get("catch_rate", 0)), int(data.get("base_exp", 0))]
		var evs: Dictionary = data.get("ev_yields", {})
		for key: String in EV_KEYS:
			row.append(int(evs.get(key, 0)))
		table[name.replace("_", "")] = row
	var keys: Array = table.keys()
	keys.sort()
	var ordered: Dictionary = {}
	for key: Variant in keys:
		ordered[key] = table[key]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_PATH.get_base_dir()))
	var file: FileAccess = FileAccess.open(OUT_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(ordered) + "\n")
	file.close()
	print("build_wild_species: %d species" % ordered.size())
	quit()
