class_name TBattleMusicFiles
extends RefCounted
## The trainer battle music a project offers, as the Trainers module's Music tab edits it: for each
## kind (the music when a trainer spots the player, the battle's, the victory's) the tracks its
## classes may choose (`TTrainerClassesPanel`), kept in the project's `data/battle_music.json`
## ({"eye": [...], "battle": [...], "win": [...]}); a project without the file offers Tessera's own
## tracks of each kind. A track is a name of Tessera's (`TBw2TrainerClasses.MUSIC_DIR`, "vs_trainer")
## or a project file ("res://assets/audio/battle_music/x.ogg"), the value a class keeps and the game
## plays (`TBw2TrainerClasses._music`).

const FILE: String = "data/battle_music.json"
## Where imported tracks go: not a folder the maps' music picker looks in (`TMapPropertiesPanel.MUSIC_DIRS`).
const IMPORT_DIR: String = "assets/audio/battle_music"
const KINDS: PackedStringArray = ["eye", "battle", "win"]
## The class field each kind fills.
const CLASS_KEYS: Dictionary[String, String] = {"eye": "eye_music", "battle": "battle_music", "win": "win_music"}
## Tessera's tracks of each kind start with these.
const PREFIXES: Dictionary[String, String] = {"eye": "eye_", "battle": "vs_", "win": "win"}
const AUDIO_EXTENSIONS: PackedStringArray = ["ogg", "mp3", "wav"]


static func path(project_dir: String) -> String:
	return project_dir.path_join(FILE)


## The kind a class field is filled from ("" for another field).
static func kind_of_key(key: String) -> String:
	for kind: String in CLASS_KEYS:
		if CLASS_KEYS[kind] == key:
			return kind
	return ""


## Whether the project chose its tracks (the file exists).
static func is_set(project_dir: String) -> bool:
	return FileAccess.file_exists(path(project_dir))


## The tracks offered for `kind`, in the project's order.
static func configured(project_dir: String, kind: String) -> PackedStringArray:
	if not is_set(project_dir):
		return defaults(kind)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(project_dir)))
	var out: PackedStringArray = PackedStringArray()
	if parsed is Dictionary and (parsed as Dictionary).get(kind) is Array:
		for value: Variant in (parsed as Dictionary)[kind] as Array:
			out.append(str(value))
	return out


## Tessera's tracks of `kind`.
static func defaults(kind: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for track: String in tessera_tracks():
		if track.begins_with(PREFIXES.get(kind, "?")):
			out.append(track)
	return out


## Every track Tessera ships, without its extension.
static func tessera_tracks() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: String = ProjectSettings.globalize_path(TBw2TrainerClasses.MUSIC_DIR)
	if DirAccess.dir_exists_absolute(dir):
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() == "ogg":
				out.append(file.get_basename())
	out.sort()
	return out


## The tracks that can be added to `kind`: Tessera's, the project's imported ones and its music
## (the maps' tracks), those already offered left out.
static func available(project_dir: String, kind: String) -> PackedStringArray:
	var taken: PackedStringArray = configured(project_dir, kind)
	var out: PackedStringArray = PackedStringArray()
	var all: PackedStringArray = tessera_tracks()
	all.append_array(imported(project_dir))
	all.append_array(TMapPropertiesPanel.music_files(project_dir))
	for track: String in all:
		if not taken.has(track) and not out.has(track):
			out.append(track)
	return out


## The tracks imported into the project (`IMPORT_DIR`).
static func imported(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: String = project_dir.path_join(IMPORT_DIR)
	if DirAccess.dir_exists_absolute(dir):
		for file: String in DirAccess.get_files_at(dir):
			if AUDIO_EXTENSIONS.has(file.get_extension().to_lower()):
				out.append("res://" + IMPORT_DIR.path_join(file))
	out.sort()
	return out


static func write(project_dir: String, lists: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(path(project_dir).get_base_dir())
	var file: FileAccess = FileAccess.open(path(project_dir), FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(lists, "\t") + "\n")
	file.close()
	return OK


## Every kind's tracks as offered now (the file's, or Tessera's).
static func all_lists(project_dir: String) -> Dictionary:
	var lists: Dictionary = {}
	for kind: String in KINDS:
		lists[kind] = Array(configured(project_dir, kind))
	return lists


## Offers `track` for `kind`.
static func add(project_dir: String, kind: String, track: String) -> Error:
	var lists: Dictionary = all_lists(project_dir)
	var tracks: Array = lists[kind] as Array
	if track.is_empty() or tracks.has(track):
		return ERR_ALREADY_EXISTS
	tracks.append(track)
	return write(project_dir, lists)


## No longer offers `track` for `kind` (classes that use it keep it).
static func remove(project_dir: String, kind: String, track: String) -> Error:
	var lists: Dictionary = all_lists(project_dir)
	(lists[kind] as Array).erase(track)
	return write(project_dir, lists)


## Copies an audio file into the project (`IMPORT_DIR`) and offers it for `kind`; returns its track
## ("" when it could not be copied).
static func import_file(project_dir: String, kind: String, file: String) -> String:
	if not AUDIO_EXTENSIONS.has(file.get_extension().to_lower()) or not FileAccess.file_exists(file):
		return ""
	var dir: String = project_dir.path_join(IMPORT_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var base: String = file.get_file().get_basename().validate_filename()
	var target: String = base + "." + file.get_extension().to_lower()
	var n: int = 2
	while FileAccess.file_exists(dir.path_join(target)) and FileAccess.get_file_as_bytes(dir.path_join(target)) != FileAccess.get_file_as_bytes(file):
		target = "%s_%d.%s" % [base, n, file.get_extension().to_lower()]
		n += 1
	if DirAccess.copy_absolute(file, dir.path_join(target)) != OK:
		return ""
	var track: String = "res://" + IMPORT_DIR.path_join(target)
	add(project_dir, kind, track)
	return track


## A track's name as lists show it: Tessera's name, or a project file's name.
static func label(track: String) -> String:
	return track.get_file().get_basename() if track.begins_with("res://") else track


## Whether the track is a project file.
static func is_project(track: String) -> bool:
	return track.begins_with("res://")


## The file of a track on disk, to listen to it in the editor ("" when it is missing).
static func file_of(project_dir: String, track: String) -> String:
	var file: String = project_dir.path_join(track.trim_prefix("res://")) if is_project(track) else ProjectSettings.globalize_path(TBw2TrainerClasses.MUSIC_DIR.path_join(track + ".ogg"))
	return file if FileAccess.file_exists(file) else ""


## A track read for the editor to play, null when it is missing or not a known audio file.
static func stream(project_dir: String, track: String) -> AudioStream:
	var file: String = file_of(project_dir, track)
	match file.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(file)
		"mp3":
			return AudioStreamMP3.load_from_file(file)
		"wav":
			return AudioStreamWAV.load_from_file(file)
	return null


## How many classes use each track of `kind` ({track: count}).
static func usage(project_dir: String, kind: String) -> Dictionary[String, int]:
	var key: String = CLASS_KEYS.get(kind, "")
	var own: Dictionary = TTrainerClassFiles.read_all(project_dir)
	var tessera: Dictionary = TBw2TrainerClasses.tessera()
	var out: Dictionary[String, int] = {}
	var ids: Dictionary[String, bool] = {}
	for id: Variant in tessera:
		ids[str(id)] = true
	for id: Variant in own:
		ids[str(id)] = true
	for id: String in ids:
		var value: Variant = (tessera.get(id, {}) as Dictionary).get(key, "") if tessera.get(id) is Dictionary else ""
		if own.get(id) is Dictionary and (own[id] as Dictionary).has(key):
			value = (own[id] as Dictionary)[key]
		var track: String = str(value)
		if not track.is_empty():
			out[track] = out.get(track, 0) + 1
	return out
