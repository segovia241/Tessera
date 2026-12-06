class_name TMapMusic
extends RefCounted
## Plays the music of the map the player is on. A map with the same music as the previous one does
## not restart it; a map with no music keeps the current one. The track comes from
## [method TMapProperties.resolve_music], which module subclasses can override (for example by season).
##
## A map with other music fades the current one out over `fade_out_seconds` and then starts its own,
## faded in over `fade_in_seconds`: pokebw2's `FieldSnd_ChangeZoneBGM` and `FieldSnd_SetZoneBGM`
## (`field_sound.c`) fade the old BGM out in 60 frames and start the new one at full volume
## (`FieldSnd_FadeInImmediate`, 0 frames). A warp waits on the black screen for that fade
## (`TMapTravel.wait_for_music`, pokebw2's `EventWaitFieldSound` in `EventMapChangeCore`).

const BUS: StringName = &"Music"
## The volume a fade starts from or goes to, in dB: silent.
const SILENT_DB: float = -80.0

## Seconds the playing music takes to fade out when a map with other music starts (pokebw2: 60 frames).
static var fade_out_seconds: float = 1.0
## Seconds a map's music takes to fade in after the old one faded out (pokebw2: 0, at full volume at once).
static var fade_in_seconds: float = 0.0

static var _player: AudioStreamPlayer
static var _fade: Tween
static var _next: AudioStream
static var _next_volume_db: float = 0.0
static var _volume_db: float = 0.0


static func play_for(map: TesseraMap) -> void:
	var props: TMapProperties = map.get_properties()
	var stream: AudioStream = props.resolve_music()
	if stream != null:
		change(map.get_tree(), stream, props.music_volume_db)


## Plays `stream` at once, ending any fade.
static func play(tree: SceneTree, stream: AudioStream, volume_db: float = 0.0) -> void:
	_kill_fade()
	var p: AudioStreamPlayer = _ensure_player(tree)
	_volume_db = volume_db
	p.volume_db = volume_db
	if p.stream == stream and (p.playing or not p.is_inside_tree()):
		return
	p.stream = stream
	if p.is_inside_tree():
		p.play()
	else:
		p.autoplay = true


## Goes to `stream` the way a map does: kept when it already plays (a fade out towards another one is
## taken back), started at once when nothing is heard, else after the playing music fades out.
static func change(tree: SceneTree, stream: AudioStream, volume_db: float = 0.0, out_seconds: float = fade_out_seconds,
		in_seconds: float = fade_in_seconds) -> void:
	var p: AudioStreamPlayer = _ensure_player(tree)
	if p.stream == stream and (p.playing or not p.is_inside_tree()):
		if is_fading():
			_kill_fade()
		_volume_db = volume_db
		p.volume_db = volume_db
		return
	if is_fading() and _next == stream:
		_next_volume_db = volume_db
		return
	if not _audible() or out_seconds <= 0.0 or not p.is_inside_tree():
		_start(tree, stream, volume_db, in_seconds)
		return
	_kill_fade()
	_next = stream
	_next_volume_db = volume_db
	_fade = p.create_tween()
	_fade.tween_method(_set_level.bind(_volume_db), 1.0, 0.0, out_seconds)
	_fade.finished.connect(func() -> void:
		_fade = null
		var target: AudioStream = _next
		_next = null
		_start(tree, target, _next_volume_db, in_seconds))


## Fades the playing music out over `seconds` and stops it; returns when it is silent.
static func fade_out(seconds: float = fade_out_seconds) -> void:
	_kill_fade()
	if not _audible() or seconds <= 0.0 or not _player.is_inside_tree():
		if is_instance_valid(_player):
			_player.stop()
		return
	var tween: Tween = _player.create_tween()
	_fade = tween
	tween.tween_method(_set_level.bind(_volume_db), 1.0, 0.0, seconds)
	await tween.finished
	if _fade == tween:
		_fade = null
		_player.stop()
		_player.volume_db = _volume_db


static func is_fading() -> bool:
	return _fade != null and _fade.is_valid() and _fade.is_running()


## The stream a fade is going to, or null.
static func next() -> AudioStream:
	return _next if is_fading() else null


static func stop() -> void:
	_kill_fade()
	if is_instance_valid(_player):
		_player.stop()
		_player.queue_free()
	_player = null


## Holds the music where it is (a fanfare plays over it) or lets it go on.
static func set_paused(paused: bool) -> void:
	if is_instance_valid(_player):
		_player.stream_paused = paused


static func current() -> AudioStream:
	return _player.stream if is_instance_valid(_player) else null


## The player's volume now, in dB (what a fade has brought it to).
static func volume_db() -> float:
	return _player.volume_db if is_instance_valid(_player) else SILENT_DB


static func _audible() -> bool:
	return is_instance_valid(_player) and _player.stream != null and _player.playing and not _player.stream_paused


static func _start(tree: SceneTree, stream: AudioStream, volume_db: float, in_seconds: float) -> void:
	play(tree, stream, SILENT_DB if in_seconds > 0.0 and _player.is_inside_tree() else volume_db)
	_volume_db = volume_db
	if in_seconds > 0.0 and _player.is_inside_tree():
		_fade = _player.create_tween()
		_fade.tween_method(_set_level.bind(volume_db), 0.0, 1.0, in_seconds)
		_fade.finished.connect(func() -> void: _fade = null)


static func _set_level(level: float, full_db: float) -> void:
	if is_instance_valid(_player):
		_player.volume_db = full_db + linear_to_db(level) if level > 0.0 else SILENT_DB


static func _kill_fade() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = null
	_next = null
	if is_instance_valid(_player):
		_player.volume_db = _volume_db


static func _ensure_player(tree: SceneTree) -> AudioStreamPlayer:
	if is_instance_valid(_player):
		return _player
	_player = AudioStreamPlayer.new()
	_player.name = "TesseraMapMusic"
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(BUS) >= 0:
		_player.bus = BUS
	tree.root.add_child.call_deferred(_player)
	return _player
