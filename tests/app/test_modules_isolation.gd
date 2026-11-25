extends TTest

const RPG_ROOTS: PackedStringArray = [
	"res://addons/tessera_runtime",
	"res://addons/tessera_ui",
	"res://app",
	"res://templates/game_base",
]
const SKIP: PackedStringArray = ["res://app/modules/pokebw2"]
const EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres", "godot", "csv", "cfg", "json"]
const MARKERS: PackedStringArray = ["pokebw2", "tessera_pokebw2", "tbw2"]


func run() -> void:
	var files: PackedStringArray = PackedStringArray()
	for root_dir: String in RPG_ROOTS:
		_collect(root_dir, files)
	check(files.size() > 20, "rpg sources found (%d)" % files.size())
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path).to_lower()
		for marker: String in MARKERS:
			check(not text.contains(marker), "%s does not reference the pokebw2 module (%s)" % [path, marker])


func _collect(dir_path: String, out: PackedStringArray) -> void:
	if SKIP.has(dir_path):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return
	for file: String in dir.get_files():
		if EXTENSIONS.has(file.get_extension()):
			out.append(dir_path.path_join(file))
	for sub: String in dir.get_directories():
		if not sub.begins_with("."):
			_collect(dir_path.path_join(sub), out)
