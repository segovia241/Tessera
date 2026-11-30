class_name TMapMusic
extends RefCounted
## Plays the music of the map the player is on. A map with the same music as the previous one does
## not restart it; a map with no music keeps the current one. The track comes from
## [method TMapProperties.resolve_music], which module subclasses can override (for example by season).

const BUS: StringName = &"Music"

static var _player: AudioStreamPlayer


static func play_for(map: TesseraMap) -> void:
	var props: TMapProperties = map.get_properties()
	var stream: AudioStream = props.resolve_music()
	if stream != null:
		play(map.get_tree(), stream, props.music_volume_db)


static func play(tree: SceneTree, stream: AudioStream, volume_db: float = 0.0) -> void:
	var p: AudioStreamPlayer = _ensure_player(tree)
	p.volume_db = volume_db
	if p.stream == stream and (p.playing or not p.is_inside_tree()):
		return
	p.stream = stream
	if p.is_inside_tree():
		p.play()
	else:
		p.autoplay = true


static func stop() -> void:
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


static func _ensure_player(tree: SceneTree) -> AudioStreamPlayer:
	if is_instance_valid(_player):
		return _player
	_player = AudioStreamPlayer.new()
	_player.name = "TesseraMapMusic"
	if AudioServer.get_bus_index(BUS) >= 0:
		_player.bus = BUS
	tree.root.add_child.call_deferred(_player)
	return _player
