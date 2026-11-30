class_name TBw2TrainerClasses
extends RefCounted
## Black 2 / White 2's trainer classes (`tr_tool.c`, tools/pokebw2/import_trainers.py), by id
## ("youngster"): their name, sex, front sprite, the music that plays when one spots the player
## (SEQ_BGM_EYE_*), the battle and victory music and the base money. A class's music and sprite
## are used only when they were imported.

const FILE: String = "res://addons/tessera_pokebw2/battle/trainers/classes.json"
const MUSIC_DIR: String = "res://addons/tessera_pokebw2/field/music"
const SPRITE_DIR: String = "res://addons/tessera_pokebw2/battle/trainers/front"
const BACK_DIR: String = "res://addons/tessera_pokebw2/battle/trainers/back"

static var _classes: Dictionary = {}


## The class `id`, empty when there is none.
static func data(id: String) -> Dictionary:
	if _classes.is_empty() and FileAccess.file_exists(FILE):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if parsed is Dictionary:
			_classes = parsed as Dictionary
	var found: Variant = _classes.get(id.strip_edges().to_lower(), {})
	return found as Dictionary if found is Dictionary else {}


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
	var folder: String = SPRITE_DIR.path_join(sprite)
	return folder if not sprite.is_empty() and FileAccess.file_exists(folder.path_join("anim.json")) else ""


static func _music(track: String) -> AudioStream:
	var path: String = MUSIC_DIR.path_join(track + ".ogg")
	return load(path) as AudioStream if not track.is_empty() and ResourceLoader.exists(path) else null
