class_name TAudio
extends RefCounted
## Audio buses every game has, created at run time when the project's bus layout lacks them, so
## each kind of sound has its own volume: music, sound effects, ambience (weather, map loops),
## interface sounds and voices (cries). Players set `bus` to one of these names.

const MASTER: StringName = &"Master"
const MUSIC: StringName = &"Music"
const SFX: StringName = &"SFX"
const AMBIENCE: StringName = &"Ambience"
const UI: StringName = &"UI"
const VOICE: StringName = &"Voice"
const BUSES: Array[StringName] = [MUSIC, SFX, AMBIENCE, UI, VOICE]
const MONO_EFFECT: String = "TesseraMono"

static var _ensured: bool = false


static var _ui_player: AudioStreamPlayer = null
static var _sfx_player: AudioStreamPlayer = null


## Plays an interface sound (a menu opening, the cursor moving) on the UI bus. One player for the
## whole game, outside the screens, so a sound is not cut when its screen closes.
static func play_ui(stream: AudioStream) -> void:
	if stream == null:
		return
	if _ui_player == null or not is_instance_valid(_ui_player):
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return
		ensure_buses()
		_ui_player = AudioStreamPlayer.new()
		_ui_player.name = "TesseraUiSounds"
		_ui_player.bus = UI
		_ui_player.max_polyphony = 4
		tree.root.add_child.call_deferred(_ui_player)
		_ui_player.ready.connect(_ui_player.play.bind(0.0), CONNECT_ONE_SHOT)
		_ui_player.stream = stream
		return
	_ui_player.stream = stream
	if _ui_player.is_inside_tree():
		_ui_player.play()


## Plays a sound effect of the world (a tree cut, a boulder pushed) on the SFX bus, from one player
## for the whole game with a few voices, so it is not cut when the map or a screen changes.
static func play_sfx(stream: AudioStream) -> void:
	if stream == null:
		return
	if _sfx_player == null or not is_instance_valid(_sfx_player):
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		if tree == null or tree.root == null:
			return
		ensure_buses()
		_sfx_player = AudioStreamPlayer.new()
		_sfx_player.name = "TesseraWorldSounds"
		_sfx_player.bus = SFX
		_sfx_player.max_polyphony = 4
		tree.root.add_child.call_deferred(_sfx_player)
		_sfx_player.ready.connect(_sfx_player.play.bind(0.0), CONNECT_ONE_SHOT)
		_sfx_player.stream = stream
		return
	_sfx_player.stream = stream
	if _sfx_player.is_inside_tree():
		_sfx_player.play()


## The stream `play_ui` played last (null before any).
static func last_ui() -> AudioStream:
	return _ui_player.stream if _ui_player != null and is_instance_valid(_ui_player) else null


## The stream `play_sfx` played last (null before any).
static func last_sfx() -> AudioStream:
	return _sfx_player.stream if _sfx_player != null and is_instance_valid(_sfx_player) else null


static func ensure_buses() -> void:
	if _ensured:
		return
	_ensured = true
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) >= 0:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, MASTER)


## Volume of a bus from 0 (silent, muted) to 1 (full).
static func set_volume(bus: StringName, linear: float) -> void:
	ensure_buses()
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	var level: float = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(index, level <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))


static func volume(bus: StringName) -> float:
	ensure_buses()
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0 or AudioServer.is_bus_mute(index):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(index)), 0.0, 1.0)


## Plays the same sound in both ears (an effect on the master bus that removes the stereo
## separation), or goes back to stereo.
static func set_mono(on: bool) -> void:
	var index: int = _mono_index()
	if index < 0:
		if not on:
			return
		var effect: AudioEffectStereoEnhance = AudioEffectStereoEnhance.new()
		effect.resource_name = MONO_EFFECT
		effect.pan_pullout = 0.0
		AudioServer.add_bus_effect(0, effect)
		index = AudioServer.get_bus_effect_count(0) - 1
	AudioServer.set_bus_effect_enabled(0, index, on)


static func is_mono() -> bool:
	var index: int = _mono_index()
	return index >= 0 and AudioServer.is_bus_effect_enabled(0, index)


static func _mono_index() -> int:
	for i: int in AudioServer.get_bus_effect_count(0):
		var effect: AudioEffect = AudioServer.get_bus_effect(0, i)
		if effect != null and effect.resource_name == MONO_EFFECT:
			return i
	return -1
