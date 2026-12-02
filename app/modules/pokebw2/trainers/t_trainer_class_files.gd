class_name TTrainerClassFiles
extends RefCounted
## A project's trainer classes as the editor's Trainers module (Classes tab) edits them: Tessera's
## (`TBw2TrainerClasses.FILE`, B2W2's, only read) with the project's changes and its own classes in
## the project's `data/trainer_classes.json` ({id: fields}: only what differs from Tessera's, or the
## whole class with `"new": true`), and the project's own front sprites in
## `assets/trainers/front/<sprite>/` (`frames.png`, `anim.json`), which the game looks at first
## (`TBw2TrainerClasses`).

## The fields a class has: its name, sex ("male", "female", "" for a pair or none), base money, the
## music when one spots the player, of the battle and of the victory, and its front sprite's folder.
const FIELDS: PackedStringArray = ["name", "sex", "money", "eye_music", "battle_music", "win_music", "front"]
const FILE: String = "data/trainer_classes.json"
const SPRITE_DIR: String = "assets/trainers/front"


static func path(project_dir: String) -> String:
	return project_dir.path_join(FILE)


## The project's file ({id: fields}).
static func read_all(project_dir: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(project_dir))) if FileAccess.file_exists(path(project_dir)) else null
	return parsed as Dictionary if parsed is Dictionary else {}


static func write_all(project_dir: String, all: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(path(project_dir).get_base_dir())
	var file: FileAccess = FileAccess.open(path(project_dir), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(all, "\t") + "\n")
	file.close()
	return OK


## Every class id, Tessera's and the project's own, sorted.
static func ids(project_dir: String) -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	for id: Variant in TBw2TrainerClasses.tessera():
		seen[str(id)] = true
	for id: Variant in read_all(project_dir):
		seen[str(id)] = true
	var out: PackedStringArray = PackedStringArray(seen.keys())
	out.sort()
	return out


## A class as the game will have it: Tessera's with the project's changes, or the project's own.
static func data(project_dir: String, id: String) -> Dictionary:
	var tessera: Variant = TBw2TrainerClasses.tessera().get(id, {})
	var out: Dictionary = (tessera as Dictionary).duplicate() if tessera is Dictionary else {}
	var changes: Variant = read_all(project_dir).get(id, {})
	if changes is Dictionary:
		out.merge(changes as Dictionary, true)
	return out


## Whether the class is the project's own (made in the editor).
static func is_new(project_dir: String, id: String) -> bool:
	var changes: Variant = read_all(project_dir).get(id, {})
	return changes is Dictionary and bool((changes as Dictionary).get("new", false))


## Whether the project changes Tessera's class `id`.
static func is_changed(project_dir: String, id: String) -> bool:
	var changes: Variant = read_all(project_dir).get(id, {})
	return changes is Dictionary and not (changes as Dictionary).is_empty() and not bool((changes as Dictionary).get("new", false))


## Sets one field of a class; a value equal to Tessera's is left to Tessera.
static func set_field(project_dir: String, id: String, key: String, value: Variant) -> Error:
	var all: Dictionary = read_all(project_dir)
	var changes: Dictionary = all.get(id, {}) as Dictionary if all.get(id) is Dictionary else {}
	var tessera: Variant = TBw2TrainerClasses.tessera().get(id, {})
	if not bool(changes.get("new", false)) and tessera is Dictionary and (tessera as Dictionary).get(key) == value:
		changes.erase(key)
	else:
		changes[key] = value
	if changes.is_empty():
		all.erase(id)
	else:
		all[id] = changes
	return write_all(project_dir, all)


## Takes the project's changes to Tessera's class `id` away.
static func restore(project_dir: String, id: String) -> Error:
	var all: Dictionary = read_all(project_dir)
	if is_new(project_dir, id):
		return ERR_UNAVAILABLE
	all.erase(id)
	return write_all(project_dir, all)


## Makes a class of the project's own named `class_name_shown`; returns its id ("" when the name is empty).
static func create(project_dir: String, class_name_shown: String) -> String:
	var base: String = class_name_shown.strip_edges().to_snake_case().validate_filename()
	if base.is_empty():
		return ""
	var id: String = base
	var n: int = 2
	var taken: PackedStringArray = ids(project_dir)
	while taken.has(id):
		id = "%s_%d" % [base, n]
		n += 1
	var all: Dictionary = read_all(project_dir)
	all[id] = {"new": true, "name": class_name_shown.strip_edges(), "sex": "", "money": 4, "eye_music": "", "battle_music": "vs_trainer", "win_music": "win2", "front": ""}
	write_all(project_dir, all)
	return id


## Deletes a class of the project's own (its sprite stays).
static func delete(project_dir: String, id: String) -> Error:
	if not is_new(project_dir, id):
		return ERR_UNAVAILABLE
	var all: Dictionary = read_all(project_dir)
	all.erase(id)
	return write_all(project_dir, all)


## Makes a front sprite of the project from a picture (one frame, drawn standing on its bottom
## middle) in `SPRITE_DIR/<id>/` and gives it to the class. Returns an error.
static func import_sprite(project_dir: String, id: String, file: String) -> Error:
	var image: Image = Image.load_from_file(file)
	if image == null or image.is_empty():
		return ERR_FILE_CANT_READ
	var folder: String = project_dir.path_join(SPRITE_DIR).path_join(id)
	DirAccess.make_dir_recursive_absolute(folder)
	image.save_png(folder.path_join("frames.png"))
	var w: int = image.get_width()
	var h: int = image.get_height()
	var anim: Dictionary = {"fps": 60, "frame_count": 1, "frames": [{"rect": [0, 0, w, h], "offset": [-floori(w / 2.0), -h]}], "sequences": []}
	var out: FileAccess = FileAccess.open(folder.path_join("anim.json"), FileAccess.WRITE)
	if out == null:
		return FileAccess.get_open_error()
	out.store_string(JSON.stringify(anim))
	out.close()
	return set_field(project_dir, id, "front", id)


## The folders of every front sprite there is (the project's and Tessera's), by name.
static func sprite_names(project_dir: String) -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	for dir: String in [project_dir.path_join(SPRITE_DIR), ProjectSettings.globalize_path(TBw2TrainerClasses.SPRITE_DIR)]:
		if DirAccess.dir_exists_absolute(dir):
			for folder: String in DirAccess.get_directories_at(dir):
				if FileAccess.file_exists(dir.path_join(folder).path_join("anim.json")):
					seen[folder] = true
	var out: PackedStringArray = PackedStringArray(seen.keys())
	out.sort()
	return out


## The first frame of a sprite folder (the project's first, then Tessera's), null when there is none.
static func sprite_texture(project_dir: String, sprite: String) -> Texture2D:
	if sprite.is_empty():
		return null
	for dir: String in [project_dir.path_join(SPRITE_DIR), ProjectSettings.globalize_path(TBw2TrainerClasses.SPRITE_DIR)]:
		var folder: String = dir.path_join(sprite)
		var anim: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("anim.json"))) if FileAccess.file_exists(folder.path_join("anim.json")) else null
		var sheet: Image = Image.load_from_file(folder.path_join("frames.png")) if FileAccess.file_exists(folder.path_join("frames.png")) else null
		if anim is Dictionary and sheet != null and not ((anim as Dictionary).get("frames", []) as Array).is_empty():
			var rect: Array = ((anim as Dictionary)["frames"] as Array)[0].get("rect", [0, 0, 0, 0]) as Array
			var region: Rect2i = Rect2i(int(rect[0]), int(rect[1]), int(rect[2]), int(rect[3]))
			if region.size.x > 0 and region.size.y > 0:
				return ImageTexture.create_from_image(sheet.get_region(region))
	return null


## The music tracks a class can use (Tessera's field music), without their extension.
static func music_tracks() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: String = ProjectSettings.globalize_path(TBw2TrainerClasses.MUSIC_DIR)
	if DirAccess.dir_exists_absolute(dir):
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() == "ogg":
				out.append(file.get_basename())
	out.sort()
	return out
