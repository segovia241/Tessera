class_name TBattleMoveAnimation
extends Node2D
## A move's animation as a scene of its own: its `AnimationPlayer` child holds what happens and
## when, so it is edited in Godot like any other animation. Scenes are made by
## `tools/pokebw2/import_move_animations.py` (`TBw2MoveAnimation` from Black 2 / White 2's own
## animations, `TSkyMoveAnimation` from Pokémon Essentials') or by hand.
##
## `TBattleEffects.play_move_animation` adds the scene to the layout as its last child (over the
## Pokémon, in the stage's coordinates), calls `setup` and awaits `play`. The scene frees itself
## when it ends and leaves the Pokémon as it found them.

signal finished

## Where the animation was imported from.
@export var source: String = ""

var user: TBattleSlot = null
var target: TBattleSlot = null
var camera: TBattleCamera = null
var move_id: String = ""
var speed: float = 1.0
var mute: bool = false

var _done: bool = false


## The scene of a move in the first of `dirs` that has it, or null. `opposing` (the user is on the
## far side) prefers `<id>_opp.tscn`, Essentials' "OppMove" version, whose user and target are
## swapped: `swapped` tells whether that one was found.
static func find(dirs: PackedStringArray, id: String, opposing: bool) -> PackedScene:
	for dir: String in dirs:
		var names: PackedStringArray = PackedStringArray([id + "_opp", id]) if opposing else PackedStringArray([id])
		for file: String in names:
			var path: String = dir.path_join(file + ".tscn")
			if ResourceLoader.exists(path):
				return load(path) as PackedScene
	return null


func setup(user_slot: TBattleSlot, target_slot: TBattleSlot, battle_camera: TBattleCamera, id: String, play_speed: float) -> void:
	user = user_slot
	target = target_slot if target_slot != null else user_slot
	camera = battle_camera
	move_id = id
	speed = play_speed if play_speed > 0.0 else 1.0


## Plays the animation (`variant`: the turn of a two-turn move) and returns when it is over.
func play(variant: int = 0) -> void:
	_start(variant)
	if not _done:
		await finished


func is_done() -> bool:
	return _done


func animation_player() -> AnimationPlayer:
	for child: Node in get_children():
		if child is AnimationPlayer:
			return child as AnimationPlayer
	return null


func _start(_variant: int) -> void:
	_end()


func _end() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()


func _play_stream(stream: AudioStream, volume: float, pitch: float) -> AudioStreamPlayer:
	if mute or stream == null:
		return null
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(TBattleMechanicEffect.SFX_BUS) >= 0:
		player.bus = TBattleMechanicEffect.SFX_BUS
	player.stream = stream
	player.volume_db = linear_to_db(clampf(volume, 0.001, 4.0))
	player.pitch_scale = clampf(pitch, 0.01, 16.0)
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
	return player
