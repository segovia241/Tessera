class_name TMusicLoops
extends RefCounted
## The Tools module's music loop tool: turns an audio file into a music that loops from a point to
## another, all with Godot (no audio editor; it also runs in the Android editor). Godot loops an OGG
## or MP3 from `loop_offset` only when it reaches the file's end, and a WAV between `loop_begin` and
## `loop_end`, so:
## - the loop ends at the file's end (an OGG or MP3): the file is copied as it is, with an `.import`
##   that loops it from the start chosen;
## - the file goes on after the loop (or is a WAV): it is decoded (`AudioStreamPlayback.mix_audio`)
##   and written as a WAV that ends where the loop ends, imported looping forward and compressed
##   (QOA).
## The files to work on are those in the project's `WORK_DIR` (with a `.gdignore`: the game never
## imports them); the music made goes to `OUT_DIR`, where the maps' and the Music tab's pickers find
## it. A loop written in the file (`LOOPSTART` / `LOOPLENGTH`, as RPG Maker and Essentials keep it)
## is read as the starting choice. What was made is kept in `RECORD` ({output: {source, start, end}}).

const WORK_DIR: String = "assets/audio/loop_work"
const OUT_DIR: String = "assets/audio/music"
const RECORD: String = "data/music_loops.json"
const EXTENSIONS: PackedStringArray = ["ogg", "mp3", "wav"]
## How near the file's end (in seconds) a loop end counts as the end.
const END_SLACK: float = 0.002
const CHUNK: int = 32768


## One audio file decoded: its samples (stereo, at `rate`), its length and the loop its tags give.
class Decoded:
	extends RefCounted
	var file: String = ""
	var frames: PackedVector2Array = PackedVector2Array()
	var rate: float = 44100.0
	var length: float = 0.0
	## The file's own sample rate (0 when Godot does not say it).
	var source_rate: float = 0.0
	## The loop the file's tags give, in seconds (-1 when it has none).
	var tag_start: float = -1.0
	var tag_end: float = -1.0
	## The loop the file's `.import` gives (an OGG or MP3 already looping), -1 when none.
	var import_start: float = -1.0


## The folder the tool works on, made with its `.gdignore` when missing.
static func work_dir(project_dir: String) -> String:
	var dir: String = project_dir.path_join(WORK_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	if not FileAccess.file_exists(dir.path_join(".gdignore")):
		var ignore: FileAccess = FileAccess.open(dir.path_join(".gdignore"), FileAccess.WRITE)
		if ignore != null:
			ignore.close()
	return dir


## The audio files in the work folder, by name.
static func files(project_dir: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var dir: String = project_dir.path_join(WORK_DIR)
	if DirAccess.dir_exists_absolute(dir):
		for file: String in DirAccess.get_files_at(dir):
			if EXTENSIONS.has(file.get_extension().to_lower()):
				out.append(file)
	out.sort()
	return out


## Copies an audio file into the work folder; returns its name there ("" when it is not audio).
static func add_file(project_dir: String, file: String) -> String:
	if not EXTENSIONS.has(file.get_extension().to_lower()) or not FileAccess.file_exists(file):
		return ""
	var target: String = file.get_file().validate_filename()
	if DirAccess.copy_absolute(file, work_dir(project_dir).path_join(target)) != OK:
		return ""
	return target


## An audio file read without importing it (an OGG, MP3 or WAV on disk), null when it cannot be.
static func load_stream(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


## Decodes a file of the work folder, null when it cannot be read.
static func decode(project_dir: String, file_name: String) -> Decoded:
	var path: String = project_dir.path_join(WORK_DIR).path_join(file_name)
	var stream: AudioStream = load_stream(path)
	if stream == null:
		return null
	var out: Decoded = Decoded.new()
	out.file = file_name
	out.rate = AudioServer.get_mix_rate()
	out.length = stream.get_length()
	var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if ogg != null:
		ogg.loop = false
		if ogg.packet_sequence != null:
			out.source_rate = ogg.packet_sequence.sampling_rate
	elif wav != null:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		out.source_rate = float(wav.mix_rate)
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_read_tags(stream, out)
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start(0.0)
	var wanted: int = int(ceil(out.length * out.rate))
	var frames: PackedVector2Array = PackedVector2Array()
	while frames.size() < wanted:
		var piece: PackedVector2Array = playback.mix_audio(1.0, mini(CHUNK, wanted - frames.size()))
		if piece.is_empty():
			break
		frames.append_array(piece)
		if not playback.is_playing():
			break
	out.frames = frames
	out.length = float(frames.size()) / out.rate
	return out


static func _read_tags(stream: AudioStream, out: Decoded) -> void:
	var tags: Dictionary = {}
	if stream.has_method(&"get_tags"):
		tags = stream.call(&"get_tags") as Dictionary
	var lower: Dictionary[String, String] = {}
	for key: Variant in tags:
		lower[str(key).to_lower()] = str(tags[key])
	if lower.has("loopstart") and out.source_rate > 0.0:
		out.tag_start = float(lower["loopstart"].to_int()) / out.source_rate
		var length: int = lower.get("looplength", "0").to_int()
		out.tag_end = (float(lower["loopstart"].to_int() + length) / out.source_rate) if length > 0 else out.length


## The loop to start from: the file's tags, else its whole length.
static func default_loop(decoded: Decoded) -> Vector2:
	if decoded.tag_start >= 0.0:
		return Vector2(decoded.tag_start, minf(decoded.tag_end, decoded.length))
	return Vector2(0.0, decoded.length)


## A stream of the decoded sound looping from `start` to `end` seconds, to listen to in the editor.
static func preview(decoded: Decoded, start: float, end: float) -> AudioStreamWAV:
	var last: int = clampi(int(round(end * decoded.rate)), 1, decoded.frames.size())
	var wav: AudioStreamWAV = _wav(decoded.frames, last, decoded.rate)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = clampi(int(round(start * decoded.rate)), 0, last - 1)
	wav.loop_end = last
	return wav


## Whether the loop ends at the file's end, so the file can be kept as it is.
static func ends_at_file_end(decoded: Decoded, end: float) -> bool:
	return absf(decoded.length - end) <= END_SLACK


## Makes the looping music of a work file in `OUT_DIR` and returns its path in the project
## ("res://assets/audio/music/name.ogg"), "" on failure. A start not before the end is refused.
static func make(project_dir: String, decoded: Decoded, start: float, end: float) -> String:
	if decoded == null or start < 0.0 or end <= start + 0.01 or end > decoded.length + END_SLACK:
		return ""
	var source: String = project_dir.path_join(WORK_DIR).path_join(decoded.file)
	var extension: String = decoded.file.get_extension().to_lower()
	var keep: bool = extension != "wav" and ends_at_file_end(decoded, end)
	var out_name: String = _out_name(project_dir, decoded.file.get_basename().validate_filename(), extension if keep else "wav")
	var out_dir: String = project_dir.path_join(OUT_DIR)
	DirAccess.make_dir_recursive_absolute(out_dir)
	var target: String = out_dir.path_join(out_name)
	var import_text: String = ""
	if keep:
		if DirAccess.copy_absolute(source, target) != OK:
			return ""
		import_text = _compressed_import(extension, start)
	else:
		var last: int = clampi(int(round(end * decoded.rate)), 1, decoded.frames.size())
		if _wav(decoded.frames, last, decoded.rate).save_to_wav(target) != OK:
			return ""
		import_text = _wav_import(int(round(start * decoded.rate)), last)
	var import_file: FileAccess = FileAccess.open(target + ".import", FileAccess.WRITE)
	if import_file == null:
		return ""
	import_file.store_string(import_text)
	import_file.close()
	var relative: String = "res://" + OUT_DIR.path_join(out_name)
	var record: Dictionary = read_record(project_dir)
	for old: Variant in record.keys():
		if str((record[old] as Dictionary).get("source", "")) == decoded.file and str(old) != relative:
			_remove_output(project_dir, str(old))
			record.erase(old)
	record[relative] = {"source": decoded.file, "start": start, "end": end}
	_write_record(project_dir, record)
	return relative


## What the tool made ({"res://...": {source, start, end}}).
static func read_record(project_dir: String) -> Dictionary:
	var path: String = project_dir.path_join(RECORD)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return parsed as Dictionary if parsed is Dictionary else {}


## The music made from a work file ("" when none yet).
static func output_of(project_dir: String, file_name: String) -> String:
	var record: Dictionary = read_record(project_dir)
	for output: Variant in record:
		if str((record[output] as Dictionary).get("source", "")) == file_name:
			return str(output)
	return ""


static func _write_record(project_dir: String, record: Dictionary) -> void:
	var path: String = project_dir.path_join(RECORD)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(record, "\t") + "\n")
		file.close()


static func _remove_output(project_dir: String, relative: String) -> void:
	var path: String = project_dir.path_join(relative.trim_prefix("res://"))
	for file: String in [path, path + ".import"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


## The output's name: the work file's, unless a music the tool did not make has it.
static func _out_name(project_dir: String, base: String, extension: String) -> String:
	var record: Dictionary = read_record(project_dir)
	var name: String = "%s.%s" % [base, extension]
	var n: int = 2
	while FileAccess.file_exists(project_dir.path_join(OUT_DIR).path_join(name)) and not record.has("res://" + OUT_DIR.path_join(name)):
		name = "%s_%d.%s" % [base, n, extension]
		n += 1
	return name


static func _wav(frames: PackedVector2Array, count: int, rate: float) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 4)
	for i: int in count:
		var frame: Vector2 = frames[i]
		data.encode_s16(i * 4, clampi(int(frame.x * 32767.0), -32768, 32767))
		data.encode_s16(i * 4 + 2, clampi(int(frame.y * 32767.0), -32768, 32767))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(rate)
	wav.data = data
	return wav


static func _compressed_import(extension: String, start: float) -> String:
	var importer: String = "oggvorbisstr" if extension == "ogg" else "mp3"
	var kind: String = "AudioStreamOggVorbis" if extension == "ogg" else "AudioStreamMP3"
	return "[remap]\n\nimporter=\"%s\"\ntype=\"%s\"\n\n[params]\n\nloop=true\nloop_offset=%s\nbpm=0\nbeat_count=0\nbar_beats=4\n" % [importer, kind, str(start)]


static func _wav_import(begin: int, end: int) -> String:
	return ("[remap]\n\nimporter=\"wav\"\ntype=\"AudioStreamWAV\"\n\n[params]\n\nforce/8_bit=false\nforce/mono=false\nforce/max_rate=false\n"
		+ "force/max_rate_hz=44100\nedit/trim=false\nedit/normalize=false\nedit/loop_mode=2\nedit/loop_begin=%d\nedit/loop_end=%d\ncompress/mode=2\n") % [begin, end]
