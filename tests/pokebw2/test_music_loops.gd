extends TTest
## Every music of the Pokémon module and template loops from its loop point (its `.import`'s
## `loop_offset`), not from the start: decoded past the file's end, what follows is what the file
## has at the loop point. Tracks played once (fanfares, `me/`) are left out.

const DIRS: PackedStringArray = [
	"res://addons/tessera_pokebw2/field/music",
	"res://addons/tessera_pokebw2/battle/wild/music",
	"res://templates/pokebw2/assets/audio/music",
]
const FILES: PackedStringArray = ["res://addons/tessera_pokebw2/art/evolution/evolution.ogg"]
## Tracks whose loop really is the whole song (B2W2's sequence loops from its first tick).
const FROM_START: PackedStringArray = ["labo.ogg", "pokecen.ogg"]
const WINDOW: int = 2048
const SLACK: int = 4


func run() -> void:
	var tracks: PackedStringArray = PackedStringArray(FILES)
	for dir: String in DIRS:
		for file: String in DirAccess.get_files_at(dir):
			if file.get_extension() == "ogg":
				tracks.append(dir.path_join(file))
	check(tracks.size() >= 16, "the music to check (%d)" % tracks.size())
	for path: String in tracks:
		_check_track(path)


func _check_track(path: String) -> void:
	var ogg: AudioStreamOggVorbis = load(path) as AudioStreamOggVorbis
	if ogg == null:
		check(false, "%s loads" % path)
		return
	var name: String = path.get_file()
	check(ogg.loop and (ogg.loop_offset > 0.0 or FROM_START.has(name)), "%s loops from its loop point (%.4f s)" % [name, ogg.loop_offset])
	var rate: float = AudioServer.get_mix_rate()
	var length: float = ogg.get_length()
	var lead: float = 0.5
	var playback: AudioStreamPlayback = ogg.instantiate_playback()
	playback.start(length - lead)
	playback.mix_audio(1.0, int(lead * rate) + WINDOW)
	var after_end: PackedVector2Array = playback.mix_audio(1.0, WINDOW)
	var to_loop: float = _nearest(ogg, ogg.loop_offset, after_end, rate)
	var to_start: float = _nearest(ogg, 0.0, after_end, rate)
	var loud: float = _distance(_piece(ogg, ogg.loop_offset), PackedVector2Array())
	if FROM_START.has(name):
		check(to_start < 0.02 * maxf(loud, 0.001), "%s goes on from the start (%.4f of %.4f)" % [name, to_start, loud])
	else:
		check(to_loop < 0.02 * maxf(loud, 0.001) and to_loop < to_start, "%s goes on from its loop point (%.4f of %.4f, from the start %.4f)" % [name, to_loop, loud, to_start])


## The smallest difference between `heard` and the sound at `from` seconds, give or take `SLACK`
## samples: Godot starts a sought playback a couple of samples off from where a loop lands.
func _nearest(ogg: AudioStreamOggVorbis, from: float, heard: PackedVector2Array, rate: float) -> float:
	var best: float = INF
	for shift: int in range(-SLACK, SLACK + 1):
		best = minf(best, _distance(heard, _piece(ogg, maxf(0.0, from + shift / rate))))
	return best


## `WINDOW` samples of the track after `WINDOW` more from `from` seconds (past the resampler's start).
func _piece(ogg: AudioStreamOggVorbis, from: float) -> PackedVector2Array:
	var playback: AudioStreamPlayback = ogg.instantiate_playback()
	playback.start(from)
	playback.mix_audio(1.0, WINDOW)
	return playback.mix_audio(1.0, WINDOW)


## How different two pieces of sound are (their mean square difference; an empty one is silence).
func _distance(a: PackedVector2Array, b: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in a.size():
		var other: Vector2 = b[i] if i < b.size() else Vector2.ZERO
		total += (a[i] - other).length_squared()
	return total / maxf(1.0, float(a.size()))
