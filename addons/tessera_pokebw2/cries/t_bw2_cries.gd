class_name TBw2Cries
extends RefCounted
## Pokémon cries. A species' cry is `<id>.ogg` (or `.wav`, `.mp3`) in the game's
## `res://assets/pokemon/cries` (the species graphics editor writes there), else in the module's art
## (1026 species, from Pokémon Essentials); a form without one uses its base
## species'. They play on the Voice bus, one at a time.
##
## Script commands: `playmoncry SPECIES, MODE` (SPECIES_PIKACHU, a species name or a variable that
## holds a dex number; MODE as pokeemerald's CRY_MODE_*: the faint mode is lower and slower) and
## `waitmoncry` (waits until it ends).

const DIRS: PackedStringArray = ["res://assets/pokemon/cries", "res://addons/tessera_pokebw2/art/pokemon/cries"]
const EXTENSIONS: PackedStringArray = ["ogg", "wav", "mp3"]
const PLAYER_NAME: String = "TesseraCry"
const MODE_NORMAL: int = 0
const MODE_DOUBLES: int = 1
const MODE_ENCOUNTER: int = 2
const MODE_HIGH_PITCH: int = 3
const MODE_ECHO_START: int = 4
const MODE_FAINT: int = 5
const MODE_ECHO_END: int = 6
const MODE_ROAR_1: int = 7
const MODE_ROAR_2: int = 8
const MODE_GROWL_1: int = 9
const MODE_GROWL_2: int = 10
const MODE_WEAK: int = 11
const MODE_WEAK_DOUBLES: int = 12
const MODE_CONSTANTS: Dictionary[String, int] = {
	"CRY_MODE_NORMAL": MODE_NORMAL, "CRY_MODE_DOUBLES": MODE_DOUBLES, "CRY_MODE_ENCOUNTER": MODE_ENCOUNTER,
	"CRY_MODE_HIGH_PITCH": MODE_HIGH_PITCH, "CRY_MODE_ECHO_START": MODE_ECHO_START, "CRY_MODE_FAINT": MODE_FAINT,
	"CRY_MODE_ECHO_END": MODE_ECHO_END, "CRY_MODE_ROAR_1": MODE_ROAR_1, "CRY_MODE_ROAR_2": MODE_ROAR_2,
	"CRY_MODE_GROWL_1": MODE_GROWL_1, "CRY_MODE_GROWL_2": MODE_GROWL_2, "CRY_MODE_WEAK": MODE_WEAK,
	"CRY_MODE_WEAK_DOUBLES": MODE_WEAK_DOUBLES,
}
const FAINT_PITCH: float = 0.8
const HIGH_PITCH: float = 1.15
const WEAK_PITCH: float = 0.9

static var _streams: Dictionary[String, AudioStream] = {}


static func register() -> void:
	for constant_name: String in MODE_CONSTANTS:
		TScript.register_constant(constant_name, MODE_CONSTANTS[constant_name])
	TScript.register("playmoncry", play_command)
	TScript.register("waitmoncry", wait_command)


## The cry file of a species ("" when it has none): its own, else its base species'.
static func path(species: String) -> String:
	var ids: PackedStringArray = [BattleUtils.to_id(species)]
	var entry: BattleSpecies = BattleDex.get_species(species)
	if entry != null and not entry.base_species.is_empty():
		ids.append(BattleUtils.to_id(entry.base_species))
	for id: String in ids:
		for dir: String in DIRS:
			for extension: String in EXTENSIONS:
				var found: String = dir.path_join(id + "." + extension)
				if ResourceLoader.exists(found):
					return found
	return ""


static func stream(species: String) -> AudioStream:
	var found: String = path(species)
	if found.is_empty():
		return null
	if not _streams.has(found):
		_streams[found] = load(found) as AudioStream
	return _streams[found]


## Plays a species' cry (stopping the one before). True when it has one. `speed` above 0 sets its
## speed and pitch together (a DS wave played faster or slower, pokebw2's `PokeVoice_AdjustSpeed`)
## instead of the mode's.
static func play(species: String, mode: int = MODE_NORMAL, speed: float = 0.0) -> bool:
	var sound: AudioStream = stream(species)
	var player: AudioStreamPlayer = _player()
	if sound == null or player == null:
		return false
	player.stop()
	player.stream = sound
	player.pitch_scale = speed if speed > 0.0 else pitch_of(mode)
	player.play()
	return true


static func pitch_of(mode: int) -> float:
	match mode:
		MODE_FAINT, MODE_ECHO_END:
			return FAINT_PITCH
		MODE_HIGH_PITCH:
			return HIGH_PITCH
		MODE_WEAK, MODE_WEAK_DOUBLES:
			return WEAK_PITCH
	return 1.0


static func is_playing() -> bool:
	var player: AudioStreamPlayer = _player(false)
	return player != null and player.playing


## The species a script argument names: SPECIES_PIKACHU, a name, or a number (a dex number, as
## pokeemerald's variables hold).
static func species_of(argument: String) -> String:
	var text: String = argument.strip_edges()
	if text.is_valid_int() or TScript.is_var_name(text):
		var number: int = TScript.value(text)
		for id: String in BattleDex.get_all_ids("species"):
			var entry: BattleSpecies = BattleDex.get_species(id)
			if entry != null and entry.num == number and entry.base_species.is_empty():
				return entry.name
		return ""
	return text.trim_prefix("SPECIES_").replace("_", " ")


static func play_command(_ctx: TScriptContext, a: PackedStringArray) -> Variant:
	var mode: int = TScript.value(TScriptCommands.arg(a, 1, "0"))
	play(species_of(TScriptCommands.arg(a, 0)), mode)
	return null


static func wait_command(_ctx: TScriptContext, _a: PackedStringArray) -> Variant:
	return func() -> bool: return not is_playing()


static func _player(make: bool = true) -> AudioStreamPlayer:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var found: AudioStreamPlayer = tree.root.get_node_or_null(PLAYER_NAME) as AudioStreamPlayer
	if found == null and make:
		TAudio.ensure_buses()
		found = AudioStreamPlayer.new()
		found.name = PLAYER_NAME
		found.bus = TAudio.VOICE
		tree.root.add_child(found)
	return found
