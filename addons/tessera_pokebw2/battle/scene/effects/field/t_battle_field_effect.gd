class_name TBattleFieldEffect
extends Node2D
## Base of the animations of field effects (`-fieldstart` / `-fieldend`): rooms and terrains.
## `TBattleEffects.field` adds the node to the layout shown, calls `setup` and awaits `start`. A
## `persistent` effect stays until `stop` (a terrain on the ground); the others free themselves
## when `start` ends. Effects of the same `group` replace each other.

signal finished

@export var persistent: bool = false
@export var group: StringName = &""

var speed: float = 1.0

var _space: Node2D = null
var _layers: Array[Node2D] = []


func setup(play_speed: float) -> void:
	speed = play_speed if play_speed > 0.0 else 1.0
	_space = get_parent() as Node2D


func start() -> void:
	pass


func stop() -> void:
	finished.emit()
	queue_free()


func _exit_tree() -> void:
	for layer: Node2D in _layers:
		if is_instance_valid(layer) and not layer.is_queued_for_deletion():
			layer.queue_free()
	_layers.clear()


## A sibling layer right before the first slot: over the backdrop and platforms, under the Pokémon.
func _ground_layer(layer: Node2D) -> void:
	_space.add_child(layer, true)
	var index: int = 0
	for child: Node in _space.get_children():
		if child is TBattleSlot:
			index = child.get_index()
			break
	_space.move_child(layer, index)
	_layers.append(layer)


func _slots() -> Array[TBattleSlot]:
	var found: Array[TBattleSlot] = []
	for child: Node in _space.get_children():
		var slot: TBattleSlot = child as TBattleSlot
		if slot != null:
			found.append(slot)
	return found


func _tween() -> Tween:
	var tween: Tween = create_tween()
	tween.set_speed_scale(speed)
	return tween


func _play_sound(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	if AudioServer.get_bus_index(TBattleMechanicEffect.SFX_BUS) >= 0:
		player.bus = TBattleMechanicEffect.SFX_BUS
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	player.play()
	player.finished.connect(player.queue_free)
