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

static var _ensured: bool = false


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
