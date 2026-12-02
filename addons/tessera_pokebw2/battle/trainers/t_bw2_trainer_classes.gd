class_name TBw2TrainerClasses
extends RefCounted
## Black 2 / White 2's trainer classes (`tr_tool.c`, tools/pokebw2/import_trainers.py), by id
## ("youngster"): their name, sex, front sprite, the music that plays when one spots the player
## (SEQ_BGM_EYE_*), the battle and victory music and the base money. A class's music and sprite
## are used only when they were imported.
##
## A project changes classes or makes its own in `PROJECT_FILE` ({id: fields}, laid over Tessera's
## class field by field; the editor's Trainers module, Classes tab), and keeps its own front sprites
## in `PROJECT_SPRITE_DIR/<sprite>/` (`frames.png`, `anim.json`, as Tessera's), looked at first.

const FILE: String = "res://addons/tessera_pokebw2/battle/trainers/classes.json"
const MUSIC_DIR: String = "res://addons/tessera_pokebw2/field/music"
const SPRITE_DIR: String = "res://addons/tessera_pokebw2/battle/trainers/front"
const BACK_DIR: String = "res://addons/tessera_pokebw2/battle/trainers/back"

## The project's classes: changes to Tessera's and its own.
const PROJECT_FILE: String = "res://data/trainer_classes.json"
const PROJECT_SPRITE_DIR: String = "res://assets/trainers/front"

static var _classes: Dictionary = {}
static var _project: Dictionary = {}
static var _project_read: bool = false


## The class `id` (Tessera's with the project's changes laid over, or the project's own), empty when
## there is none.
static func data(id: String) -> Dictionary:
	var key: String = id.strip_edges().to_lower()
	var found: Variant = tessera().get(key, {})
	var out: Dictionary = (found as Dictionary).duplicate() if found is Dictionary else {}
	var changes: Variant = project().get(key, {})
	if changes is Dictionary:
		out.merge(changes as Dictionary, true)
	return out


## Tessera's classes ({id: fields}), read once.
static func tessera() -> Dictionary:
	if _classes.is_empty() and FileAccess.file_exists(FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			_classes = parsed as Dictionary
	return _classes


## The game's project classes file ({id: fields}), read once.
static func project() -> Dictionary:
	if not _project_read:
		_project_read = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROJECT_FILE)) if FileAccess.file_exists(PROJECT_FILE) else null
		_project = parsed as Dictionary if parsed is Dictionary else {}
	return _project


## Every class id, Tessera's and the project's own, sorted.
static func ids() -> PackedStringArray:
	var seen: Dictionary[String, bool] = {}
	for id: Variant in tessera():
		seen[str(id)] = true
	for id: Variant in project():
		seen[str(id)] = true
	var out: PackedStringArray = PackedStringArray(seen.keys())
	out.sort()
	return out


## Forgets the project's file (it changed).
static func forget() -> void:
	_project = {}
	_project_read = false


static func eye_music(id: String) -> AudioStream:
	return _music(str(data(id).get("eye_music", "")))


static func battle_music(id: String) -> AudioStream:
	return _music(str(data(id).get("battle_music", "")))


static func victory_music(id: String) -> AudioStream:
	return _music(str(data(id).get("win_music", "")))


## The folder of the class's front sprite (`frames.png`, `anim.json`), "" when it was not imported.
## The player's back sprite (Nate's, or Rosa's for a girl: the save's `player_gender`), or "" when
## it is not imported (`tools/pokebw2/import_trainers.py back/pkmn_trainer_nate`).
static func player_back_sprite() -> String:
	var girl: bool = TSave.state() != null and int(TSave.state().get_var(&"player_gender")) == 1
	return back_sprite(girl)


## The back sprite of a player of either gender (Rosa for a girl, Nate for a boy); empty when not
## imported.
static func back_sprite(girl: bool) -> String:
	var folder: String = BACK_DIR.path_join("pkmn_trainer_rosa" if girl else "pkmn_trainer_nate")
	return folder if FileAccess.file_exists(folder.path_join("anim.json")) else ""


## The front sprite of a player of either gender (Rosa for a girl, Nate for a boy), as the other
## player of a battle between players sees them; empty when not imported.
static func player_front_sprite(girl: bool) -> String:
	var folder: String = SPRITE_DIR.path_join("pkmn_trainer_rosa" if girl else "pkmn_trainer_nate")
	return folder if FileAccess.file_exists(folder.path_join("anim.json")) else ""


static func front_sprite(id: String) -> String:
	var sprite: String = str(data(id).get("front", ""))
	if sprite.is_empty():
		return ""
	for dir: String in [PROJECT_SPRITE_DIR, SPRITE_DIR]:
		var folder: String = dir.path_join(sprite)
		if FileAccess.file_exists(folder.path_join("anim.json")):
			return folder
	return ""


## A class's track: a name of Tessera's (`MUSIC_DIR`, "vs_trainer") or a file of the project
## ("res://assets/audio/battle_music/x.ogg", chosen in the editor's Music tab).
static func _music(track: String) -> AudioStream:
	var path: String = track if track.begins_with("res://") else MUSIC_DIR.path_join(track + ".ogg")
	return load(path) as AudioStream if not track.is_empty() and ResourceLoader.exists(path) else null
